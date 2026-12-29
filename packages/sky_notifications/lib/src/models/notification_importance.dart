/// Importance level for Android notification channels.
enum NotificationImportance {
  /// Unspecified importance; falls back to platform default.
  unspecified,

  /// No sound and does not appear in the status bar.
  min,

  /// No sound.
  low,

  /// Shows everywhere, makes noise, but does not visually intrude.
  defaultImportance,

  /// Shows everywhere, makes noise, and peeks on screen.
  high,

  /// Highest importance; peaks on screen and plays sound.
  max,
}
