---
name: sky-notifications
description: Guidelines on using sky_notifications for push and local notifications
---

# sky_notifications Guidelines

This package provides a single Clean Architecture contract (`NotificationService`), minimal models (`PushMessage`, `NotificationInitOptions`, `NotificationChannelConfig`), sealed failures (`NotificationFailure`), and a unified `FirebaseNotificationService` backed by FCM + `flutter_local_notifications`.

## Guidelines & Checklists

### 1. Program Against `NotificationService`
* Depend on `NotificationService` in app repositories, use cases, and coordinators — never import `firebase_messaging` or `flutter_local_notifications` inside feature domain/BLoC layers.
* Bind `FirebaseNotificationService` once in your app DI module (`RegisterModule`).

### 2. Initialization & Background Handler
* Register the background handler in `main.dart` after `Firebase.initializeApp(...)`:
  - Use `firebaseMessagingBackgroundHandler` for single-flavor apps using default `Firebase.initializeApp()`.
  - Define an app-level `@pragma('vm:entry-point')` handler calling `Firebase.initializeApp(options: ...)` when using flavored `DefaultFirebaseOptions`.
* Keep `NotificationInitOptions.requestPermissionOnInit` as `false` (default) so notification permission prompts happen contextually (for example, on `DashboardPage`) rather than on cold start.

### 3. Foreground & Tap Handling
* On Android, `FirebaseNotificationService` displays foreground `RemoteMessage`s with `hasNotification == true` locally and forwards local taps onto `onMessageOpenedApp` with `PushMessage.data`.
* On Apple platforms, `setForegroundNotificationPresentationOptions` handles foreground display; do not manually trigger `show(...)` for incoming FCM messages on iOS/macOS to avoid duplicate banners.
* Check `getInitialMessage()` once after splash/auth routing settles to handle terminated-state notification launches.

### 4. Failure Handling
* Handle `NotificationFailure` via exhaustive `switch` (`NotificationInitializationFailure`, `NotificationPermissionDeniedFailure`, `NotificationTokenUnavailableFailure`, `NotificationOperationFailure`, `UnknownNotificationFailure`).
