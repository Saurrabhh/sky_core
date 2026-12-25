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

  /// {@macro notification_permission_denied_failure}
  const factory NotificationFailure.permissionDenied({
    required String message,
    String? code,
  }) = NotificationPermissionDeniedFailure._;

  /// {@macro notification_token_unavailable_failure}
  const factory NotificationFailure.tokenUnavailable({
    required String message,
    String? code,
  }) = NotificationTokenUnavailableFailure._;

  /// {@macro notification_initialization_failure}
  const factory NotificationFailure.initializationFailed({
    required String message,
    String? code,
  }) = NotificationInitializationFailure._;

  /// {@macro notification_show_local_failure}
  const factory NotificationFailure.showLocalFailed({
    required String message,
    String? code,
  }) = NotificationShowLocalFailure._;

  /// {@macro notification_topic_subscription_failure}
  const factory NotificationFailure.topicSubscriptionFailed({
    required String message,
    String? topic,
    String? code,
  }) = NotificationTopicSubscriptionFailure._;

  /// {@macro unknown_notification_failure}
  const factory NotificationFailure.unknown({
    required String message,
    String? code,
  }) = UnknownNotificationFailure._;
}

/// {@template notification_permission_denied_failure}
/// Failure returned when a notification operation is blocked by missing OS
/// notification permission.
/// {@endtemplate}
class NotificationPermissionDeniedFailure extends NotificationFailure {
  /// {@macro notification_permission_denied_failure}
  const NotificationPermissionDeniedFailure._({
    required super.message,
    super.code,
  });
}

/// {@template notification_token_unavailable_failure}
/// Failure returned when retrieving or deleting the push device token fails.
/// {@endtemplate}
class NotificationTokenUnavailableFailure extends NotificationFailure {
  /// {@macro notification_token_unavailable_failure}
  const NotificationTokenUnavailableFailure._({
    required super.message,
    super.code,
  });
}

/// {@template notification_initialization_failure}
/// Failure returned when initializing push or local notification services
/// fails.
/// {@endtemplate}
class NotificationInitializationFailure extends NotificationFailure {
  /// {@macro notification_initialization_failure}
  const NotificationInitializationFailure._({
    required super.message,
    super.code,
  });
}

/// {@template notification_show_local_failure}
/// Failure returned when displaying or cancelling a local notification fails.
/// {@endtemplate}
class NotificationShowLocalFailure extends NotificationFailure {
  /// {@macro notification_show_local_failure}
  const NotificationShowLocalFailure._({
    required super.message,
    super.code,
  });
}

/// {@template notification_topic_subscription_failure}
/// Failure returned when subscribing to or unsubscribing from a push topic
/// fails.
/// {@endtemplate}
class NotificationTopicSubscriptionFailure extends NotificationFailure {
  /// {@macro notification_topic_subscription_failure}
  const NotificationTopicSubscriptionFailure._({
    required super.message,
    this.topic,
    super.code,
  });

  /// The topic name associated with this failure, if applicable.
  final String? topic;

  @override
  List<Object?> get props => [...super.props, topic];
}

/// {@template unknown_notification_failure}
/// Failure returned when an unexpected error occurs during a notification
/// operation.
/// {@endtemplate}
class UnknownNotificationFailure extends NotificationFailure {
  /// {@macro unknown_notification_failure}
  const UnknownNotificationFailure._({
    required super.message,
    super.code,
  });
}
