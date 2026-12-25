import 'package:sky_architecture/sky_architecture.dart';
import 'package:sky_notifications/src/models/notification_init_options.dart';

/// {@template local_notification_service}
/// Service contract for displaying and managing local OS notifications.
/// {@endtemplate}
abstract interface class LocalNotificationService {
  /// Initializes local notification channels and tap listeners using
  /// [options].
  FutureEitherFailureUnit initialize({
    required NotificationInitOptions options,
  });

  /// Displays a local notification with the given [id], [title], and [body].
  ///
  /// Optionally attaches a JSON-serializable [payload] delivered on tap and
  /// targets a specific [channelId] (defaults to the configured default
  /// channel).
  FutureEitherFailureUnit show({
    required int id,
    required String title,
    required String body,
    Map<String, dynamic>? payload,
    String? channelId,
  });

  /// Cancels the local notification with [id].
  FutureEitherFailureUnit cancel(int id);

  /// Cancels all active and pending local notifications.
  FutureEitherFailureUnit cancelAll();

  /// Returns the decoded payload if the app was cold-launched by tapping a
  /// local notification, or `null` otherwise.
  Future<Map<String, dynamic>?> getInitialPayload();

  /// Stream of decoded payloads emitted when the user taps a local
  /// notification.
  Stream<Map<String, dynamic>> get onNotificationTap;

  /// Releases internal stream controllers.
  Future<void> dispose();
}
