# sky_notifications

Minimal push and local notification package for Sky Core applications, pairing a single Clean Architecture `NotificationService` contract with Firebase Cloud Messaging (`firebase_messaging`) and `flutter_local_notifications`.

## Features

* **Unified Service (`NotificationService`):** Single contract and `FirebaseNotificationService` implementation handling both push notifications and local OS notification display.
* **Foreground & Background Handling:** Automatically displays Android foreground heads-up notifications when `showForegroundNotifications` is `true`, while relying on APNs foreground presentation on Apple platforms.
* **Cold-Launch & Tap Routing:** Normalizes FCM background taps, foreground local notification taps (`onMessageOpenedApp`), and terminated cold launches (`getInitialMessage()`).
* **Minimal `PushMessage`:** Carries `id`, `title`, `body`, `data`, and `hasNotification`.
* **Permission Integration:** Delegates notification permission requests to `PermissionHandler` (`sky_permission_handler`) and synchronizes Apple `FirebaseMessaging.requestPermission` settings.
* **Sealed Failure Hierarchy:** Exhaustive `NotificationFailure` variants (`NotificationInitializationFailure`, `NotificationPermissionDeniedFailure`, `NotificationTokenUnavailableFailure`, `NotificationOperationFailure`, `UnknownNotificationFailure`).

## Installation

```yaml
dependencies:
  sky_notifications: ^0.1.0
```

## Platform Setup

### Android
1. Add `<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>` in `android/app/src/main/AndroidManifest.xml`.
2. Add default channel, icon, and Firebase Installation ID opt-in metadata under `<application>`:
   ```xml
   <meta-data
       android:name="com.google.firebase.messaging.default_notification_channel_id"
       android:value="your_default_channel_id" />
   <meta-data
       android:name="com.google.firebase.messaging.default_notification_icon"
       android:resource="@drawable/ic_notification" />
   <meta-data
       android:name="firebase_messaging_installation_id_enabled"
       android:value="true" />
   ```
3. Enable core library desugaring in `android/app/build.gradle` (required by `flutter_local_notifications`).

### iOS
1. Enable **Push Notifications** and **Background Modes -> Remote notifications** capabilities in Xcode.
2. Add `<key>FirebaseMessagingInstallationIdEnabled</key><true/>` in `ios/Runner/Info.plist`.
3. Upload an APNs key (`.p8`) to Firebase Console.

## Usage

```dart
import 'package:sky_notifications/sky_notifications.dart';
import 'package:sky_permission_handler/sky_permission_handler.dart';

final notificationService = FirebaseNotificationService(
  permissionHandler: const PermissionHandler(),
);

await notificationService.initialize(
  const NotificationInitOptions(
    defaultChannel: NotificationChannelConfig(
      id: 'general',
      name: 'General Notifications',
      description: 'Default app notifications',
    ),
    androidDefaultIcon: '@drawable/ic_notification',
  ),
);
```
