import 'package:equatable/equatable.dart';
import 'package:sky_notifications/src/models/notification_channel_config.dart';

/// {@template notification_init_options}
/// Options passed to `NotificationService.initialize`.
/// {@endtemplate}
final class NotificationInitOptions extends Equatable {
  /// {@macro notification_init_options}
  const NotificationInitOptions({
    required this.defaultChannel,
    this.additionalChannels = const [],
    this.androidDefaultIcon = '@mipmap/ic_launcher',
    this.requestPermissionOnInit = false,
    this.showForegroundNotifications = true,
    this.iosPresentAlert = true,
    this.iosPresentBadge = true,
    this.iosPresentSound = true,
  });

  /// Default notification channel used when no explicit channel ID is given.
  final NotificationChannelConfig defaultChannel;

  /// Extra channels created during initialization.
  final List<NotificationChannelConfig> additionalChannels;

  /// Android drawable/mipmap resource used as the default small icon.
  final String androidDefaultIcon;

  /// Whether to request notification permission automatically during
  /// initialization. Defaults to `false` so apps can prompt contextually.
  final bool requestPermissionOnInit;

  /// Whether incoming foreground push notifications with display content are
  /// surfaced visually (via local notifications on Android and APNs foreground
  /// presentation on Apple platforms).
  final bool showForegroundNotifications;

  /// Whether Apple foreground notifications show a banner/alert.
  final bool iosPresentAlert;

  /// Whether Apple foreground notifications update the app icon badge.
  final bool iosPresentBadge;

  /// Whether Apple foreground notifications play a sound.
  final bool iosPresentSound;

  /// All channels to register (default + additional).
  List<NotificationChannelConfig> get allChannels => [
    defaultChannel,
    ...additionalChannels,
  ];

  /// Finds the configured channel for [channelId], falling back to
  /// [defaultChannel].
  NotificationChannelConfig resolveChannel(String? channelId) {
    if (channelId == null) {
      return defaultChannel;
    }
    for (final channel in allChannels) {
      if (channel.id == channelId) {
        return channel;
      }
    }
    return defaultChannel;
  }

  @override
  List<Object?> get props => [
    defaultChannel,
    additionalChannels,
    androidDefaultIcon,
    requestPermissionOnInit,
    showForegroundNotifications,
    iosPresentAlert,
    iosPresentBadge,
    iosPresentSound,
  ];
}
