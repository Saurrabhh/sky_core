import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sky_notifications/src/failures/notification_failure.dart';
import 'package:sky_notifications/src/models/notification_channel_config.dart';
import 'package:sky_notifications/src/models/notification_importance.dart';
import 'package:sky_notifications/src/models/notification_init_options.dart';
import 'package:sky_notifications/src/models/push_message.dart';

/// Mapping helpers converting [RemoteMessage] instances into [PushMessage].
extension RemoteMessageX on RemoteMessage {
  /// Converts this [RemoteMessage] to a minimal [PushMessage].
  PushMessage toPushMessage() => PushMessage(
    id: messageId,
    title: notification?.title,
    body: notification?.body,
    data: Map<String, dynamic>.unmodifiable(data),
  );

  /// Android channel identifier supplied by the remote payload, if any.
  String? get androidChannelId => notification?.android?.channelId;

  /// Stable positive 31-bit notification ID for displaying this message
  /// locally.
  int get localNotificationId {
    final raw = messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch;
    return raw & 0x7FFFFFFF;
  }
}

/// Mapping helpers converting local [NotificationResponse] payloads into
/// [PushMessage].
extension NotificationResponseX on NotificationResponse {
  /// Converts this [NotificationResponse] to a [PushMessage].
  PushMessage toPushMessage() =>
      PushMessage(data: decodeNotificationPayload(payload));
}

/// Decodes a raw JSON notification payload string into an unmodifiable map.
Map<String, dynamic> decodeNotificationPayload(String? raw) {
  if (raw == null || raw.isEmpty) {
    return const <String, dynamic>{};
  }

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
    return Map<String, dynamic>.unmodifiable(<String, dynamic>{
      'rawPayload': raw,
    });
  } on FormatException {
    return Map<String, dynamic>.unmodifiable(<String, dynamic>{
      'rawPayload': raw,
    });
  }
}

/// Mapping helpers for [NotificationImportance].
extension NotificationImportanceX on NotificationImportance {
  /// Android notification [Importance] equivalent.
  Importance get toAndroidImportance => switch (this) {
    NotificationImportance.unspecified => Importance.unspecified,
    NotificationImportance.min => Importance.min,
    NotificationImportance.low => Importance.low,
    NotificationImportance.defaultImportance => Importance.defaultImportance,
    NotificationImportance.high => Importance.high,
    NotificationImportance.max => Importance.max,
  };

  /// Android notification [Priority] equivalent.
  Priority get toAndroidPriority => switch (this) {
    NotificationImportance.unspecified ||
    NotificationImportance.defaultImportance => Priority.defaultPriority,
    NotificationImportance.min => Priority.min,
    NotificationImportance.low => Priority.low,
    NotificationImportance.high => Priority.high,
    NotificationImportance.max => Priority.max,
  };
}

/// Mapping helpers for [NotificationChannelConfig].
extension NotificationChannelConfigX on NotificationChannelConfig {
  /// Converts this configuration into an [AndroidNotificationChannel].
  AndroidNotificationChannel toAndroidChannel() {
    final customSound = soundName;
    return AndroidNotificationChannel(
      id,
      name,
      description: description,
      importance: importance.toAndroidImportance,
      enableVibration: enableVibration,
      playSound: playSound,
      sound: playSound && customSound != null
          ? RawResourceAndroidNotificationSound(customSound)
          : null,
    );
  }

  /// Builds platform [NotificationDetails] using [options] presentation flags.
  NotificationDetails toNotificationDetails(NotificationInitOptions options) {
    final customSound = soundName;
    final androidDetails = AndroidNotificationDetails(
      id,
      name,
      channelDescription: description,
      importance: importance.toAndroidImportance,
      priority: importance.toAndroidPriority,
      enableVibration: enableVibration,
      playSound: playSound,
      sound: playSound && customSound != null
          ? RawResourceAndroidNotificationSound(customSound)
          : null,
    );
    final darwinDetails = DarwinNotificationDetails(
      presentAlert: options.iosPresentAlert,
      presentBadge: options.iosPresentBadge,
      presentSound: options.iosPresentSound && playSound,
      sound: playSound ? customSound : null,
    );
    return NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }
}

/// Mapping helpers converting [FirebaseException] into [NotificationFailure].
extension FirebaseNotificationExceptionX on FirebaseException {
  /// Maps this [FirebaseException] to a [NotificationFailure].
  NotificationFailure toNotificationFailure({
    required NotificationFailure Function(String message, String? code)
    fallback,
  }) {
    final trimmed = message?.trim();
    final resolvedMessage = (trimmed != null && trimmed.isNotEmpty)
        ? trimmed
        : 'Firebase notification error ($code).';

    if (code == 'permission-denied' || code == 'authorization-denied') {
      return NotificationFailure.permissionDenied(
        message: resolvedMessage,
        code: code,
      );
    }

    return fallback(resolvedMessage, code);
  }
}
