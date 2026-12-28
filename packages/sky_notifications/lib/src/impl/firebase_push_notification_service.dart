import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sky_architecture/sky_architecture.dart';
import 'package:sky_notifications/src/contracts/local_notification_service.dart';
import 'package:sky_notifications/src/contracts/push_notification_service.dart';
import 'package:sky_notifications/src/failures/notification_failure.dart';
import 'package:sky_notifications/src/models/notification_init_options.dart';
import 'package:sky_notifications/src/models/push_message.dart';
import 'package:sky_permission_handler/sky_permission_handler.dart';

/// {@template firebase_push_notification_service}
/// Implementation of [PushNotificationService] backed by Firebase Cloud
/// Messaging, [LocalNotificationService] (for Android foreground heads-up
/// display), and [PermissionHandler].
/// {@endtemplate}
class FirebasePushNotificationService implements PushNotificationService {
  /// {@macro firebase_push_notification_service}
  FirebasePushNotificationService({
    this._permissionHandler = const PermissionHandler(),
    FirebaseMessaging? messaging,
    this._localNotificationService,
  }) : _messaging = messaging ?? FirebaseMessaging.instance;

  final PermissionHandler _permissionHandler;
  final FirebaseMessaging _messaging;
  final LocalNotificationService? _localNotificationService;

  final StreamController<String> _tokenRefreshController =
      StreamController<String>.broadcast();
  final StreamController<PushMessage> _foregroundController =
      StreamController<PushMessage>.broadcast();
  final StreamController<PushMessage> _openedAppController =
      StreamController<PushMessage>.broadcast();

  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedAppSub;
  StreamSubscription<String>? _onTokenRefreshSub;
  StreamSubscription<Map<String, dynamic>>? _localTapSub;

  NotificationInitOptions? _options;
  String? _lastRegisteredToken;
  FutureEitherFailure<String?>? _inFlightGetToken;
  int _tokenEpoch = 0;
  bool _initialized = false;

  @override
  Stream<String> get onTokenRefresh => _tokenRefreshController.stream;

  @override
  Stream<PushMessage> get onForegroundMessage => _foregroundController.stream;

  @override
  Stream<PushMessage> get onMessageOpenedApp => _openedAppController.stream;

  @override
  FutureEitherFailureUnit initialize(NotificationInitOptions options) async {
    if (_initialized) {
      return const Right(unit);
    }

    try {
      if (_isApplePlatform) {
        await _messaging.setForegroundNotificationPresentationOptions(
          alert: options.iosPresentAlert,
          badge: options.iosPresentBadge,
          sound: options.iosPresentSound,
        );
      }

      final localService = _localNotificationService;
      if (localService != null) {
        final localResult = await localService.initialize(options: options);
        if (localResult case Left(:final value)) {
          return Left(value);
        }
        _localTapSub = localService.onNotificationTap.listen(_handleLocalTap);
      }

      _options = options;
      _onMessageSub = FirebaseMessaging.onMessage.listen(
        _handleForegroundMessage,
      );
      _onOpenedAppSub = FirebaseMessaging.onMessageOpenedApp.listen(
        _handleMessageOpenedApp,
      );
      // firebase_messaging 17's onRegistered emits FIDs rather than FCM tokens;
      // onTokenRefresh remains required for FCM token rotation.
      // ignore: deprecated_member_use
      _onTokenRefreshSub = _messaging.onTokenRefresh.listen(
        _handleTokenRefresh,
      );

      _initialized = true;

      if (options.requestPermissionOnInit) {
        await requestPermission();
      }

      return const Right(unit);
    } on FirebaseException catch (e) {
      return Left(
        _mapFirebaseException(
          e,
          fallback: (message, code) => NotificationFailure.initializationFailed(
            message: message,
            code: code,
          ),
        ),
      );
    } on PlatformException catch (e) {
      return Left(
        NotificationFailure.initializationFailed(
          message:
              e.message ?? 'Platform error initializing push notifications.',
          code: e.code,
        ),
      );
    } on Exception catch (e) {
      return Left(
        NotificationFailure.initializationFailed(
          message: 'Failed to initialize push notifications: $e',
        ),
      );
    }
  }

  @override
  FutureEitherFailure<PermissionStatus> requestPermission() async {
    final PermissionStatus status;
    try {
      status = await _permissionHandler.request(Permission.notification);
    } on PlatformException catch (e) {
      return Left(
        NotificationFailure.permissionDenied(
          message:
              e.message ?? 'Platform error requesting notification permission.',
          code: e.code,
        ),
      );
    } on Exception catch (e) {
      return Left(
        NotificationFailure.unknown(
          message: 'Unexpected error requesting notification permission: $e',
        ),
      );
    }

    if (_isApplePlatform) {
      try {
        final settings = await _messaging.requestPermission(
          alert: _options?.iosPresentAlert ?? true,
          badge: _options?.iosPresentBadge ?? true,
          sound: _options?.iosPresentSound ?? true,
        );
        if (settings.authorizationStatus == AuthorizationStatus.provisional &&
            status.isDenied) {
          return const Right(PermissionStatus.provisional);
        }
      } on FirebaseException catch (e) {
        return Left(
          _mapFirebaseException(
            e,
            fallback: (message, code) =>
                NotificationFailure.unknown(message: message, code: code),
          ),
        );
      } on PlatformException catch (e) {
        return Left(
          NotificationFailure.unknown(
            message: e.message ?? 'Platform error requesting iOS push access.',
            code: e.code,
          ),
        );
      }
    }

    return Right(status);
  }

  @override
  FutureEitherFailure<PermissionStatus> getPermissionStatus() async {
    try {
      return Right(await Permission.notification.status);
    } on PlatformException catch (e) {
      return Left(
        NotificationFailure.unknown(
          message:
              e.message ?? 'Platform error checking notification permission.',
          code: e.code,
        ),
      );
    } on Exception catch (e) {
      return Left(
        NotificationFailure.unknown(
          message: 'Unexpected error checking notification permission: $e',
        ),
      );
    }
  }

  @override
  FutureEitherFailure<String?> getToken() async {
    final cachedToken = _lastRegisteredToken;
    if (cachedToken != null) {
      return Right(cachedToken);
    }

    final inFlight = _inFlightGetToken;
    if (inFlight != null) {
      return inFlight;
    }

    final future = _fetchToken();
    _inFlightGetToken = future;
    return future;
  }

  FutureEitherFailure<String?> _fetchToken() async {
    final epoch = _tokenEpoch;

    try {
      // firebase_messaging 17's register()/onRegistered uses FIDs and does not
      // resolve immediately; getToken() returns the FCM registration token.
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (epoch == _tokenEpoch) {
        _lastRegisteredToken = token;
      }
      return Right(token);
    } on FirebaseException catch (e) {
      return Left(
        _mapFirebaseException(
          e,
          fallback: (message, code) => NotificationFailure.tokenUnavailable(
            message: message,
            code: code,
          ),
        ),
      );
    } on PlatformException catch (e) {
      return Left(
        NotificationFailure.tokenUnavailable(
          message: e.message ?? 'Platform error retrieving push token.',
          code: e.code,
        ),
      );
    } on Exception catch (e) {
      return Left(
        NotificationFailure.tokenUnavailable(
          message: 'Failed to retrieve push token: $e',
        ),
      );
    } finally {
      _inFlightGetToken = null;
    }
  }

  @override
  FutureEitherFailureUnit deleteToken() async {
    try {
      _tokenEpoch++;
      _lastRegisteredToken = null;
      _inFlightGetToken = null;
      // firebase_messaging 17 deprecates deleteToken() in favor of unregister()
      // (FIDs), whereas FCM token invalidation still uses deleteToken().
      // ignore: deprecated_member_use
      await _messaging.deleteToken();
      return const Right(unit);
    } on FirebaseException catch (e) {
      return Left(
        _mapFirebaseException(
          e,
          fallback: (message, code) => NotificationFailure.tokenUnavailable(
            message: message,
            code: code,
          ),
        ),
      );
    } on PlatformException catch (e) {
      return Left(
        NotificationFailure.tokenUnavailable(
          message: e.message ?? 'Platform error deleting push token.',
          code: e.code,
        ),
      );
    } on Exception catch (e) {
      return Left(
        NotificationFailure.tokenUnavailable(
          message: 'Failed to delete push token: $e',
        ),
      );
    }
  }

  @override
  Future<PushMessage?> getInitialMessage() async {
    try {
      final remoteMessage = await _messaging.getInitialMessage();
      if (remoteMessage != null) {
        return _mapRemoteMessage(remoteMessage, fromBackground: true);
      }

      final localPayload = await _localNotificationService?.getInitialPayload();
      if (localPayload != null && localPayload.isNotEmpty) {
        return PushMessage(
          data: Map<String, dynamic>.unmodifiable(localPayload),
          fromBackground: true,
        );
      }

      return null;
    } on FirebaseException {
      return null;
    } on PlatformException {
      return null;
    } on Exception {
      return null;
    }
  }

  @override
  FutureEitherFailureUnit subscribeToTopic(String topic) async {
    try {
      await _messaging.subscribeToTopic(topic);
      return const Right(unit);
    } on FirebaseException catch (e) {
      return Left(
        _mapFirebaseException(
          e,
          fallback: (message, code) =>
              NotificationFailure.topicSubscriptionFailed(
                message: message,
                topic: topic,
                code: code,
              ),
        ),
      );
    } on PlatformException catch (e) {
      return Left(
        NotificationFailure.topicSubscriptionFailed(
          message: e.message ?? 'Platform error subscribing to topic "$topic".',
          topic: topic,
          code: e.code,
        ),
      );
    } on Exception catch (e) {
      return Left(
        NotificationFailure.topicSubscriptionFailed(
          message: 'Failed to subscribe to topic "$topic": $e',
          topic: topic,
        ),
      );
    }
  }

  @override
  FutureEitherFailureUnit unsubscribeFromTopic(String topic) async {
    try {
      await _messaging.unsubscribeFromTopic(topic);
      return const Right(unit);
    } on FirebaseException catch (e) {
      return Left(
        _mapFirebaseException(
          e,
          fallback: (message, code) =>
              NotificationFailure.topicSubscriptionFailed(
                message: message,
                topic: topic,
                code: code,
              ),
        ),
      );
    } on PlatformException catch (e) {
      return Left(
        NotificationFailure.topicSubscriptionFailed(
          message:
              e.message ?? 'Platform error unsubscribing from topic "$topic".',
          topic: topic,
          code: e.code,
        ),
      );
    } on Exception catch (e) {
      return Left(
        NotificationFailure.topicSubscriptionFailed(
          message: 'Failed to unsubscribe from topic "$topic": $e',
          topic: topic,
        ),
      );
    }
  }

  @override
  Future<void> dispose() async {
    await Future.wait([
      ?_onMessageSub?.cancel(),
      ?_onOpenedAppSub?.cancel(),
      ?_onTokenRefreshSub?.cancel(),
      ?_localTapSub?.cancel(),
    ]);
    _onMessageSub = null;
    _onOpenedAppSub = null;
    _onTokenRefreshSub = null;
    _localTapSub = null;
    _tokenEpoch++;
    _lastRegisteredToken = null;
    _inFlightGetToken = null;

    if (!_tokenRefreshController.isClosed) {
      await _tokenRefreshController.close();
    }
    if (!_foregroundController.isClosed) {
      await _foregroundController.close();
    }
    if (!_openedAppController.isClosed) {
      await _openedAppController.close();
    }

    _initialized = false;
    _options = null;
  }

  bool get _isApplePlatform =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  void _handleForegroundMessage(RemoteMessage message) {
    final pushMessage = _mapRemoteMessage(message, fromBackground: false);
    if (!_foregroundController.isClosed) {
      _foregroundController.add(pushMessage);
    }

    final options = _options;
    final localService = _localNotificationService;
    if (options != null &&
        options.showForegroundNotifications &&
        localService != null &&
        defaultTargetPlatform == TargetPlatform.android &&
        pushMessage.hasNotification) {
      unawaited(
        localService.show(
          id: _notificationIdFor(message),
          title: pushMessage.title ?? '',
          body: pushMessage.body ?? '',
          payload: pushMessage.data,
          channelId:
              message.notification?.android?.channelId ??
              options.defaultChannel.id,
        ),
      );
    }
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    if (_openedAppController.isClosed) {
      return;
    }
    _openedAppController.add(_mapRemoteMessage(message, fromBackground: true));
  }

  void _handleLocalTap(Map<String, dynamic> payload) {
    if (_openedAppController.isClosed) {
      return;
    }
    _openedAppController.add(
      PushMessage(
        data: Map<String, dynamic>.unmodifiable(payload),
      ),
    );
  }

  void _handleTokenRefresh(String token) {
    _lastRegisteredToken = token;
    if (!_tokenRefreshController.isClosed) {
      _tokenRefreshController.add(token);
    }
  }

  PushMessage _mapRemoteMessage(
    RemoteMessage message, {
    required bool fromBackground,
  }) => PushMessage(
    id: message.messageId,
    title: message.notification?.title,
    body: message.notification?.body,
    data: Map<String, dynamic>.unmodifiable(message.data),
    sentTime: message.sentTime,
    fromBackground: fromBackground,
    imageUrl:
        message.notification?.android?.imageUrl ??
        message.notification?.apple?.imageUrl,
  );

  int _notificationIdFor(RemoteMessage message) {
    final raw =
        message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch;
    return raw & 0x7FFFFFFF;
  }

  NotificationFailure _mapFirebaseException(
    FirebaseException exception, {
    required NotificationFailure Function(String message, String? code)
    fallback,
  }) {
    final message = exception.message?.trim();
    final resolvedMessage = (message != null && message.isNotEmpty)
        ? message
        : 'Firebase notification error (${exception.code}).';

    if (exception.code == 'permission-denied' ||
        exception.code == 'authorization-denied') {
      return NotificationFailure.permissionDenied(
        message: resolvedMessage,
        code: exception.code,
      );
    }

    return fallback(resolvedMessage, exception.code);
  }
}
