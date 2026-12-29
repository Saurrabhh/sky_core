import 'package:equatable/equatable.dart';

/// {@template push_message}
/// Minimal, provider-agnostic representation of a push notification or tap
/// payload.
/// {@endtemplate}
final class PushMessage extends Equatable {
  /// {@macro push_message}
  const PushMessage({
    this.id,
    this.title,
    this.body,
    this.data = const <String, dynamic>{},
  });

  /// Optional provider message identifier.
  final String? id;

  /// Notification title, if present.
  final String? title;

  /// Notification body, if present.
  final String? body;

  /// Arbitrary key-value payload attached to the notification.
  final Map<String, dynamic> data;

  /// Whether the message carries a visible notification title or body.
  bool get hasNotification => title != null || body != null;

  @override
  List<Object?> get props => [id, title, body, data];
}
