import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sky_architecture/sky_architecture.dart';
import 'package:sky_notifications/src/contracts/notification_service.dart';
import 'package:sky_notifications/src/extensions/notification_mapping_extensions.dart';
import 'package:sky_notifications/src/failures/notification_failure.dart';
import 'package:sky_notifications/src/models/notification_init_options.dart';
import 'package:sky_notifications/src/models/push_message.dart';
import 'package:sky_permission_handler/sky_permission_handler.dart';

/// {@template firebase_notification_service}
/// Unified [NotificationService] backed by Firebase Cloud Messaging,
/// `flutter_local_notifications`, and [PermissionHandler].
/// {@endtemplate}
class FirebaseNotificationService implements NotificationService {
  /// {@macro firebase_notification_service}
  FirebaseNotificationService({
    this._permissionHandler = const PermissionHandler(),
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? localPlugin,
  }) : _messaging = messaging ?? FirebaseMessaging.instance,
       _localPlugin = localPlugin ?? FlutterLocalNotificationsPlugin();

  static const Duration _registrationTimeout = Duration(seconds: 10);

  final PermissionHandler _permissionHandler;
  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _localPlugin;

  StreamController<String> _tokenRefreshController =
      StreamController<String>.broadcast();
  StreamController<PushMessage> _foregroundController =
      StreamController<PushMessage>.broadcast();
  StreamController<PushMessage> _openedAppController =
      StreamController<PushMessage>.broadcast();

  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedAppSub;
  StreamSubscription<String>? _onRegisteredSub;
  StreamSubscription<String>? _onUnregisteredSub;

  NotificationInitOptions? _options;
  String? _lastRegisteredToken;
  FutureEitherFailure<String?>? _inFlightGetToken;
  Completer<String?>? _pendingTokenCompleter;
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

    _ensureControllersOpen();

    return _guard(
      () async {
        if (_isApplePlatform) {
          await _messaging.setForegroundNotificationPresentationOptions(
            alert: options.iosPresentAlert,
            badge: options.iosPresentBadge,
            sound: options.iosPresentSound,
          );
        }

        final localInitialized = await _initializeLocalNotifications(options);
        if (!localInitialized) {
          throw PlatformException(
            code: 'local-init-failed',
            message: 'FlutterLocalNotificationsPlugin failed to initialize.',
          );
        }

        _options = options;
        _onMessageSub = FirebaseMessaging.onMessage.listen(
          _handleForegroundMessage,
        );
        _onOpenedAppSub = FirebaseMessaging.onMessageOpenedApp.listen(
          _handleMessageOpenedApp,
        );
        _onRegisteredSub = _messaging.onRegistered.listen(_handleRegistered);
        _onUnregisteredSub = _messaging.onUnregistered.listen(
          _handleUnregistered,
        );

        _initialized = true;

        if (options.requestPermissionOnInit) {
          await requestPermission();
        }

        return unit;
      },
      onError: (message, code) => NotificationFailure.initializationFailed(
        message: message,
        code: code,
      ),
    );
  }

  @override
  FutureEitherFailure<PermissionStatus> requestPermission() => _guard(
    () async {
      final status = await _permissionHandler.request(Permission.notification);

      if (_isApplePlatform) {
        final settings = await _messaging.requestPermission(
          alert: _options?.iosPresentAlert ?? true,
          badge: _options?.iosPresentBadge ?? true,
          sound: _options?.iosPresentSound ?? true,
        );
        if (settings.authorizationStatus == AuthorizationStatus.provisional &&
            status.isDenied) {
          return PermissionStatus.provisional;
        }
      }

      return status;
    },
    onError: (message, code) => NotificationFailure.permissionDenied(
      message: message,
      code: code,
    ),
  );

  @override
  FutureEitherFailure<PermissionStatus> getPermissionStatus() => _guard(
    () => Permission.notification.status,
    onError: (message, code) =>
        NotificationFailure.unknown(message: message, code: code),
  );

  @override
  FutureEitherFailure<String?> getToken() {
    final cachedToken = _lastRegisteredToken;
    if (cachedToken != null) {
      return Future.value(Right(cachedToken));
    }

    final inFlight = _inFlightGetToken;
    if (inFlight != null) {
      return inFlight;
    }

    final future = _fetchRegistrationId();
    _inFlightGetToken = future;
    return future;
  }

  @override
  FutureEitherFailureUnit deleteToken() => _guard(
    () async {
      _invalidateTokenState();
      await _messaging.unregister();
      return unit;
    },
    onError: (message, code) => NotificationFailure.tokenUnavailable(
      message: message,
      code: code,
    ),
  );

  @override
  FutureEitherFailureUnit show({
    required int id,
    String? title,
    String? body,
    Map<String, dynamic>? payload,
    String? channelId,
  }) {
    final options = _options;
    if (!_initialized || options == null) {
      return Future.value(
        const Left(
          NotificationFailure.operationFailed(
            message:
                'NotificationService must be initialized before showing '
                'notifications.',
          ),
        ),
      );
    }

    return _guard(
      () async {
        final channel = options.resolveChannel(channelId);
        await _localPlugin.show(
          id: id,
          title: title,
          body: body,
          notificationDetails: channel.toNotificationDetails(options),
          payload: payload != null ? jsonEncode(payload) : null,
        );
        return unit;
      },
      onError: (message, code) => NotificationFailure.operationFailed(
        message: message,
        code: code,
      ),
    );
  }

  @override
  FutureEitherFailureUnit cancel(int id) => _guard(
    () async {
      await _localPlugin.cancel(id: id);
      return unit;
    },
    onError: (message, code) => NotificationFailure.operationFailed(
      message: message,
      code: code,
    ),
  );

  @override
  FutureEitherFailureUnit cancelAll() => _guard(
    () async {
      await _localPlugin.cancelAll();
      return unit;
    },
    onError: (message, code) => NotificationFailure.operationFailed(
      message: message,
      code: code,
    ),
  );

  @override
  Future<PushMessage?> getInitialMessage() async {
    try {
      final remoteMessage = await _messaging.getInitialMessage();
      if (remoteMessage != null) {
        return remoteMessage.toPushMessage();
      }

      final details = await _localPlugin.getNotificationAppLaunchDetails();
      final response = details?.notificationResponse;
      if (details != null &&
          details.didNotificationLaunchApp &&
          response != null) {
        return response.toPushMessage();
      }

      return null;
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> dispose() async {
    await Future.wait([
      ?_onMessageSub?.cancel(),
      ?_onOpenedAppSub?.cancel(),
      ?_onRegisteredSub?.cancel(),
      ?_onUnregisteredSub?.cancel(),
    ]);
    _onMessageSub = null;
    _onOpenedAppSub = null;
    _onRegisteredSub = null;
    _onUnregisteredSub = null;
    _invalidateTokenState();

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

  void _ensureControllersOpen() {
    if (_tokenRefreshController.isClosed) {
      _tokenRefreshController = StreamController<String>.broadcast();
    }
    if (_foregroundController.isClosed) {
      _foregroundController = StreamController<PushMessage>.broadcast();
    }
    if (_openedAppController.isClosed) {
      _openedAppController = StreamController<PushMessage>.broadcast();
    }
  }

  FutureEitherFailure<T> _guard<T>(
    Future<T> Function() action, {
    required NotificationFailure Function(String message, String? code)
    onError,
  }) async {
    try {
      return Right(await action());
    } on FirebaseException catch (e) {
      return Left(e.toNotificationFailure(fallback: onError));
    } on PlatformException catch (e) {
      return Left(
        onError(e.message ?? 'Platform notification error.', e.code),
      );
    } on Exception catch (e) {
      return Left(onError('$e', null));
    }
  }

  Future<bool> _initializeLocalNotifications(
    NotificationInitOptions options,
  ) async {
    final androidSettings = AndroidInitializationSettings(
      options.androidDefaultIcon,
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    final initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    final initialized = await _localPlugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _handleLocalTap,
    );
    if (initialized == false) {
      return false;
    }

    final androidPlugin = _localPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      for (final channel in options.allChannels) {
        await androidPlugin.createNotificationChannel(
          channel.toAndroidChannel(),
        );
      }
    }

    return true;
  }

  FutureEitherFailure<String?> _fetchRegistrationId() {
    final epoch = _tokenEpoch;
    final completer = Completer<String?>();
    _pendingTokenCompleter = completer;

    return _guard<String?>(
      () async {
        StreamSubscription<String>? fallbackSub;
        try {
          if (_onRegisteredSub == null) {
            fallbackSub = _messaging.onRegistered.listen(_handleRegistered);
          }

          await _messaging.register();

          final cachedAfterRegister = _lastRegisteredToken;
          if (cachedAfterRegister != null && !completer.isCompleted) {
            completer.complete(cachedAfterRegister);
          }

          final token = await completer.future.timeout(
            _registrationTimeout,
            onTimeout: () => _lastRegisteredToken,
          );

          if (epoch != _tokenEpoch) {
            return null;
          }
          if (token != null) {
            _lastRegisteredToken = token;
          }
          return token;
        } finally {
          if (identical(_pendingTokenCompleter, completer)) {
            _pendingTokenCompleter = null;
          }
          await fallbackSub?.cancel();
          _inFlightGetToken = null;
        }
      },
      onError: (message, code) => NotificationFailure.tokenUnavailable(
        message: message,
        code: code,
      ),
    );
  }

  void _invalidateTokenState() {
    _tokenEpoch++;
    _lastRegisteredToken = null;
    _inFlightGetToken = null;
    final completer = _pendingTokenCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete(null);
    }
    _pendingTokenCompleter = null;
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final pushMessage = message.toPushMessage();
    if (!_foregroundController.isClosed) {
      _foregroundController.add(pushMessage);
    }

    final options = _options;
    if (options != null &&
        options.showForegroundNotifications &&
        defaultTargetPlatform == TargetPlatform.android &&
        pushMessage.hasNotification) {
      unawaited(
        show(
          id: message.localNotificationId,
          title: pushMessage.title,
          body: pushMessage.body,
          payload: pushMessage.data,
          channelId: message.androidChannelId ?? options.defaultChannel.id,
        ),
      );
    }
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    if (!_openedAppController.isClosed) {
      _openedAppController.add(message.toPushMessage());
    }
  }

  void _handleLocalTap(NotificationResponse response) {
    if (!_openedAppController.isClosed) {
      _openedAppController.add(response.toPushMessage());
    }
  }

  void _handleRegistered(String token) {
    _lastRegisteredToken = token;
    final completer = _pendingTokenCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete(token);
    }
    if (!_tokenRefreshController.isClosed) {
      _tokenRefreshController.add(token);
    }
  }

  void _handleUnregistered(String _) {
    _invalidateTokenState();
  }
}
