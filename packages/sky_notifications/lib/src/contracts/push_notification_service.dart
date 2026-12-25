import 'package:sky_architecture/sky_architecture.dart';
import 'package:sky_notifications/src/models/notification_init_options.dart';
import 'package:sky_notifications/src/models/push_message.dart';
import 'package:sky_permission_handler/sky_permission_handler.dart';

/// {@template push_notification_service}
/// Service contract for push notification initialization, permission requests,
/// device token lifecycle, foreground/tap streams, and topic subscriptions.
/// {@endtemplate}
abstract interface class PushNotificationService {
  /// Initializes push notification listeners, Apple foreground presentation
  /// options, and optional local foreground display using [options].
  FutureEitherFailureUnit initialize(NotificationInitOptions options);

  /// Requests OS notification permission and returns the resulting
  /// [PermissionStatus].
  FutureEitherFailure<PermissionStatus> requestPermission();

  /// Checks the current OS notification [PermissionStatus] without prompting.
  FutureEitherFailure<PermissionStatus> getPermissionStatus();

  /// Retrieves the current push registration token, or `null` if unavailable.
  FutureEitherFailure<String?> getToken();

  /// Deletes the current push registration token from the device.
  FutureEitherFailureUnit deleteToken();

  /// Stream emitting new tokens whenever the push token rotates.
  Stream<String> get onTokenRefresh;

  /// Stream of incoming push messages received while the app is in the
  /// foreground.
  Stream<PushMessage> get onForegroundMessage;

  /// Stream of push messages emitted when the user taps a notification to open
  /// the app from background or foreground local display.
  Stream<PushMessage> get onMessageOpenedApp;

  /// Returns the [PushMessage] if the app was cold-launched from a terminated
  /// state by tapping a notification, or `null` otherwise.
  Future<PushMessage?> getInitialMessage();

  /// Subscribes the device to push [topic].
  FutureEitherFailureUnit subscribeToTopic(String topic);

  /// Unsubscribes the device from push [topic].
  FutureEitherFailureUnit unsubscribeFromTopic(String topic);

  /// Cancels internal subscriptions and closes streams.
  Future<void> dispose();
}
