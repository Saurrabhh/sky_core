import 'package:sky_architecture/sky_architecture.dart';
import 'package:sky_notifications/src/models/notification_init_options.dart';
import 'package:sky_notifications/src/models/push_message.dart';
import 'package:sky_permission_handler/sky_permission_handler.dart';

/// {@template notification_service}
/// Unified service contract for push and local notifications, permissions,
/// device registration tokens, and message streams.
/// {@endtemplate}
abstract interface class NotificationService {
  /// Initializes push/local notification listeners, platform channels, and
  /// presentation options using [options].
  FutureEitherFailureUnit initialize(NotificationInitOptions options);

  /// Requests OS notification permission and returns the resolved
  /// [PermissionStatus].
  FutureEitherFailure<PermissionStatus> requestPermission();

  /// Returns the current OS notification [PermissionStatus] without prompting.
  FutureEitherFailure<PermissionStatus> getPermissionStatus();

  /// Retrieves the current registration identifier/token, or `null` if
  /// unavailable.
  FutureEitherFailure<String?> getToken();

  /// Unregisters the current device registration token/identifier.
  FutureEitherFailureUnit deleteToken();

  /// Displays a local notification using the configured channel for
  /// [channelId] (or [NotificationInitOptions.defaultChannel]).
  FutureEitherFailureUnit show({
    required int id,
    String? title,
    String? body,
    Map<String, dynamic>? payload,
    String? channelId,
  });

  /// Cancels the local notification with [id].
  FutureEitherFailureUnit cancel(int id);

  /// Cancels all active and pending local notifications.
  FutureEitherFailureUnit cancelAll();

  /// Returns the [PushMessage] if the app was cold-launched by tapping a
  /// notification, or `null` otherwise.
  Future<PushMessage?> getInitialMessage();

  /// Stream emitting updated registration tokens/identifiers.
  Stream<String> get onTokenRefresh;

  /// Stream of push messages received while the app is in the foreground.
  Stream<PushMessage> get onForegroundMessage;

  /// Stream of messages emitted when the user taps a notification to open
  /// the app.
  Stream<PushMessage> get onMessageOpenedApp;

  /// Cancels internal subscriptions and closes streams.
  Future<void> dispose();
}
