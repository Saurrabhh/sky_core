import 'package:sky_architecture/sky_architecture.dart';

/// {@template notification_failure}
/// Base sealed failure class for push and local notification operations.
/// {@endtemplate}
sealed class NotificationFailure extends Failure {
  /// {@macro notification_failure}
  const NotificationFailure({
    required super.message,
    super.code,
  });

  /// Failure returned when initializing notifications fails.
  const factory NotificationFailure.initializationFailed({
    required String message,
    String? code,
  }) = NotificationInitializationFailure._;

  /// Failure returned when notification permission is denied or blocked.
  const factory NotificationFailure.permissionDenied({
    required String message,
    String? code,
  }) = NotificationPermissionDeniedFailure._;

  /// Failure returned when registering or unregistering the device fails.
  const factory NotificationFailure.tokenUnavailable({
    required String message,
    String? code,
  }) = NotificationTokenUnavailableFailure._;

  /// Failure returned when a local notification operation fails.
  const factory NotificationFailure.operationFailed({
    required String message,
    String? code,
  }) = NotificationOperationFailure._;

  /// Failure returned for unexpected notification errors.
  const factory NotificationFailure.unknown({
    required String message,
    String? code,
  }) = UnknownNotificationFailure._;
}

/// Failure when initializing push or local notification services fails.
class NotificationInitializationFailure extends NotificationFailure {
  const NotificationInitializationFailure._({
    required super.message,
    super.code,
  });
}

/// Failure when OS notification permission is denied or unavailable.
class NotificationPermissionDeniedFailure extends NotificationFailure {
  const NotificationPermissionDeniedFailure._({
    required super.message,
    super.code,
  });
}

/// Failure when registering or unregistering the push registration fails.
class NotificationTokenUnavailableFailure extends NotificationFailure {
  const NotificationTokenUnavailableFailure._({
    required super.message,
    super.code,
  });
}

/// Failure when displaying or cancelling local notifications fails.
class NotificationOperationFailure extends NotificationFailure {
  const NotificationOperationFailure._({
    required super.message,
    super.code,
  });
}

/// Failure when an unexpected notification error occurs.
class UnknownNotificationFailure extends NotificationFailure {
  const UnknownNotificationFailure._({
    required super.message,
    super.code,
  });
}
