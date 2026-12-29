import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Default top-level background message handler for Firebase Cloud Messaging.
///
/// Register in `main.dart` after `Firebase.initializeApp(...)`:
/// ```dart
/// FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
/// ```
///
/// If your app uses flavored `FirebaseOptions` (for example
/// `DefaultFirebaseOptions`), define an app-level `@pragma('vm:entry-point')`
/// handler that initializes Firebase with those options instead.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp();
  }
}
