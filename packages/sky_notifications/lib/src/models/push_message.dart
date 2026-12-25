import 'package:equatable/equatable.dart';

/// {@template push_message}
/// Provider-agnostic representation of an incoming push notification or tap
/// payload.
/// {@endtemplate}
final class PushMessage extends Equatable {
  /// {@macro push_message}
  const PushMessage({
    this.id,
    this.title,
    this.body,
    this.data = const <String, dynamic>{},
    this.sentTime,
    this.fromBackground = false,
    this.imageUrl,
  });

  /// Optional provider message identifier.
  final String? id;

  /// Notification title, if present.
  final String? title;

  /// Notification body, if present.
  final String? body;

  /// Arbitrary key-value payload attached to the notification.
  final Map<String, dynamic> data;

  /// Timestamp when the message was sent, if supplied by the provider.
  final DateTime? sentTime;

  /// Whether the message originated from a background or terminated-state tap.
  final bool fromBackground;

  /// Optional image URL attached to the notification payload.
  final String? imageUrl;

  /// Whether the message carries visible notification title or body content.
  bool get hasNotification => title != null || body != null;

  @override
  List<Object?> get props => [
    id,
    title,
    body,
    data,
    sentTime,
    fromBackground,
    imageUrl,
  ];
}
