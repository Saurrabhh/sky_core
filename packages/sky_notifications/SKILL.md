---
name: sky-notifications
description: Guidelines on using sky_notifications for push and local notifications
---

# sky_notifications Guidelines

This package provides Clean Architecture contracts (`PushNotificationService`, `LocalNotificationService`), models (`PushMessage`, `NotificationInitOptions`, `NotificationChannelConfig`), sealed failures (`NotificationFailure`), and default FCM + `flutter_local_notifications` implementations.

## Guidelines & Checklists

### 1. Program Against Contracts
* Depend on `PushNotificationService` and `LocalNotificationService` in app repositories, use cases, and coordinators — never import `firebase_messaging` or `flutter_local_notifications` inside feature domain/BLoC layers.
* Bind `LocalNotificationServiceImpl` and `FirebasePushNotificationService` in your app DI module (`RegisterModule`).

### 2. Initialization & Background Handler
* Register the background handler in `main.dart` after `Firebase.initializeApp(...)`:
  - Use `firebaseMessagingBackgroundHandler` for single-flavor apps using default `Firebase.initializeApp()`.
  - Define an app-level `@pragma('vm:entry-point')` handler calling `Firebase.initializeApp(options: ...)` when using flavored `DefaultFirebaseOptions`.
* Keep `NotificationInitOptions.requestPermissionOnInit` as `false` (default) so notification permission prompts happen contextually (for example, on `DashboardPage`) rather than on cold start.

### 3. Foreground & Tap Handling
* On Android, `FirebasePushNotificationService` routes foreground `RemoteMessage`s with notification content to `LocalNotificationService.show(...)` and forwards local taps onto `onMessageOpenedApp` with `PushMessage.data`.
* On Apple platforms, `setForegroundNotificationPresentationOptions` handles foreground display; do not manually trigger `LocalNotificationService.show(...)` for incoming FCM messages on iOS/macOS to avoid duplicate banners.
* Check `getInitialMessage()` once after splash/auth routing settles to handle terminated-state notification launches.

### 4. Failure Handling
* Handle `NotificationFailure` via exhaustive `switch` (`NotificationPermissionDeniedFailure`, `NotificationTokenUnavailableFailure`, `NotificationInitializationFailure`, `NotificationShowLocalFailure`, `NotificationTopicSubscriptionFailure`, `UnknownNotificationFailure`).
