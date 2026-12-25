import 'package:equatable/equatable.dart';
import 'package:sky_notifications/src/models/notification_importance.dart';

/// {@template notification_channel_config}
/// Configuration describing an Android notification channel and shared
/// presentation defaults (vibration, sound).
/// {@endtemplate}
final class NotificationChannelConfig extends Equatable {
  /// {@macro notification_channel_config}
  const NotificationChannelConfig({
    required this.id,
    required this.name,
    this.description,
    this.importance = NotificationImportance.high,
    this.enableVibration = true,
    this.playSound = true,
    this.soundName,
  });

  /// Unique identifier of the notification channel.
  final String id;

  /// User-visible name of the channel in OS notification settings.
  final String name;

  /// Optional user-visible description of the channel.
  final String? description;

  /// Channel importance level on Android.
  final NotificationImportance importance;

  /// Whether notifications on this channel trigger vibration.
  final bool enableVibration;

  /// Whether notifications on this channel play a sound.
  final bool playSound;

  /// Optional custom sound resource name (Android raw resource or iOS bundle
  /// filename).
  final String? soundName;

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    importance,
    enableVibration,
    playSound,
    soundName,
  ];
}
