import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sky_architecture/sky_architecture.dart';
import 'package:sky_notifications/src/contracts/local_notification_service.dart';
import 'package:sky_notifications/src/failures/notification_failure.dart';
import 'package:sky_notifications/src/models/notification_channel_config.dart';
import 'package:sky_notifications/src/models/notification_importance.dart';
import 'package:sky_notifications/src/models/notification_init_options.dart';

/// {@template local_notification_service_impl}
/// Default implementation of [LocalNotificationService] backed by
/// `flutter_local_notifications`.
/// {@endtemplate}
class LocalNotificationServiceImpl implements LocalNotificationService {
  /// {@macro local_notification_service_impl}
  LocalNotificationServiceImpl({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final StreamController<Map<String, dynamic>> _tapController =
      StreamController<Map<String, dynamic>>.broadcast();

  NotificationInitOptions? _options;
  bool _initialized = false;

  @override
  Stream<Map<String, dynamic>> get onNotificationTap => _tapController.stream;

  @override
  FutureEitherFailureUnit initialize({
    required NotificationInitOptions options,
  }) async {
    if (_initialized) {
      return const Right(unit);
    }

    try {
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

      final result = await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _handleNotificationResponse,
      );

      if (result == false) {
        return const Left(
          NotificationFailure.initializationFailed(
            message: 'FlutterLocalNotificationsPlugin failed to initialize.',
          ),
        );
      }

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        for (final channel in options.allChannels) {
          await androidPlugin.createNotificationChannel(
            _toAndroidChannel(channel),
          );
        }
      }

      _options = options;
      _initialized = true;
      return const Right(unit);
    } on PlatformException catch (e) {
      return Left(
        NotificationFailure.initializationFailed(
          message:
              e.message ?? 'Platform error initializing local notifications.',
          code: e.code,
        ),
      );
    } on Exception catch (e) {
      return Left(
        NotificationFailure.initializationFailed(
          message: 'Failed to initialize local notifications: $e',
        ),
      );
    }
  }

  @override
  FutureEitherFailureUnit show({
    required int id,
    required String title,
    required String body,
    Map<String, dynamic>? payload,
    String? channelId,
  }) async {
    final options = _options;
    if (!_initialized || options == null) {
      return const Left(
        NotificationFailure.showLocalFailed(
          message:
              'LocalNotificationService must be initialized before showing '
              'notifications.',
        ),
      );
    }

    try {
      final channel = _resolveChannel(options, channelId);
      final soundName = channel.soundName;
      final androidDetails = AndroidNotificationDetails(
        channel.id,
        channel.name,
        channelDescription: channel.description,
        importance: _mapImportance(channel.importance),
        priority: _mapPriority(channel.importance),
        enableVibration: channel.enableVibration,
        playSound: channel.playSound,
        sound: channel.playSound && soundName != null
            ? RawResourceAndroidNotificationSound(soundName)
            : null,
      );
      final darwinDetails = DarwinNotificationDetails(
        presentAlert: options.iosPresentAlert,
        presentBadge: options.iosPresentBadge,
        presentSound: options.iosPresentSound && channel.playSound,
        sound: channel.playSound ? soundName : null,
      );
      final details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
      );

      final encodedPayload = payload != null ? jsonEncode(payload) : null;
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: encodedPayload,
      );
      return const Right(unit);
    } on PlatformException catch (e) {
      return Left(
        NotificationFailure.showLocalFailed(
          message: e.message ?? 'Platform error displaying local notification.',
          code: e.code,
        ),
      );
    } on Exception catch (e) {
      return Left(
        NotificationFailure.showLocalFailed(
          message: 'Failed to display local notification: $e',
        ),
      );
    }
  }

  @override
  FutureEitherFailureUnit cancel(int id) async {
    try {
      await _plugin.cancel(id: id);
      return const Right(unit);
    } on PlatformException catch (e) {
      return Left(
        NotificationFailure.showLocalFailed(
          message: e.message ?? 'Platform error cancelling notification.',
          code: e.code,
        ),
      );
    } on Exception catch (e) {
      return Left(
        NotificationFailure.showLocalFailed(
          message: 'Failed to cancel notification $id: $e',
        ),
      );
    }
  }

  @override
  FutureEitherFailureUnit cancelAll() async {
    try {
      await _plugin.cancelAll();
      return const Right(unit);
    } on PlatformException catch (e) {
      return Left(
        NotificationFailure.showLocalFailed(
          message: e.message ?? 'Platform error cancelling all notifications.',
          code: e.code,
        ),
      );
    } on Exception catch (e) {
      return Left(
        NotificationFailure.showLocalFailed(
          message: 'Failed to cancel all notifications: $e',
        ),
      );
    }
  }

  @override
  Future<Map<String, dynamic>?> getInitialPayload() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) {
        return null;
      }

      final raw = details.notificationResponse?.payload;
      if (raw == null || raw.isEmpty) {
        return const <String, dynamic>{};
      }
      return _decodePayload(raw);
    } on PlatformException {
      return null;
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> dispose() async {
    if (!_tapController.isClosed) {
      await _tapController.close();
    }
    _initialized = false;
    _options = null;
  }

  void _handleNotificationResponse(NotificationResponse response) {
    if (_tapController.isClosed) {
      return;
    }

    final raw = response.payload;
    if (raw == null || raw.isEmpty) {
      _tapController.add(const <String, dynamic>{});
      return;
    }
    _tapController.add(_decodePayload(raw));
  }

  Map<String, dynamic> _decodePayload(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return Map<String, dynamic>.unmodifiable(decoded);
      }
      if (decoded is Map) {
        return Map<String, dynamic>.unmodifiable(
          Map<String, dynamic>.from(decoded),
        );
      }
      return <String, dynamic>{'rawPayload': raw};
    } on FormatException {
      return <String, dynamic>{'rawPayload': raw};
    }
  }

  NotificationChannelConfig _resolveChannel(
    NotificationInitOptions options,
    String? channelId,
  ) {
    if (channelId == null) {
      return options.defaultChannel;
    }
    for (final channel in options.allChannels) {
      if (channel.id == channelId) {
        return channel;
      }
    }
    return options.defaultChannel;
  }

  AndroidNotificationChannel _toAndroidChannel(
    NotificationChannelConfig config,
  ) {
    final soundName = config.soundName;
    return AndroidNotificationChannel(
      config.id,
      config.name,
      description: config.description,
      importance: _mapImportance(config.importance),
      enableVibration: config.enableVibration,
      playSound: config.playSound,
      sound: config.playSound && soundName != null
          ? RawResourceAndroidNotificationSound(soundName)
          : null,
    );
  }

  Importance _mapImportance(NotificationImportance importance) =>
      switch (importance) {
        NotificationImportance.unspecified => Importance.unspecified,
        NotificationImportance.min => Importance.min,
        NotificationImportance.low => Importance.low,
        NotificationImportance.defaultImportance =>
          Importance.defaultImportance,
        NotificationImportance.high => Importance.high,
        NotificationImportance.max => Importance.max,
      };

  Priority _mapPriority(NotificationImportance importance) =>
      switch (importance) {
        NotificationImportance.unspecified ||
        NotificationImportance.defaultImportance => Priority.defaultPriority,
        NotificationImportance.min => Priority.min,
        NotificationImportance.low => Priority.low,
        NotificationImportance.high => Priority.high,
        NotificationImportance.max => Priority.max,
      };
}
