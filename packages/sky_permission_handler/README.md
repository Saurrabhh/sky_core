# sky_permission_handler

Generic runtime permission handling package for Sky Core applications, wrapping [`permission_handler`](https://pub.dev/packages/permission_handler) and re-exporting its permission types directly.

## Features

* **Focused Wrapper (`PermissionHandler`):** Provides `request(Permission)` (handling all `PermissionStatus` outcomes cleanly) and `openSettings()`.
* **Full `permission_handler` Re-export:** Re-exports `package:permission_handler/permission_handler.dart` so apps get `Permission`, `PermissionStatus`, getters, and status checks without adding a separate `permission_handler` dependency.

## Installation

```yaml
dependencies:
  sky_permission_handler: ^0.1.0
```

## Platform Setup

Configure native permissions for each permission your app requests:
- **Android:** Declare `<uses-permission .../>` entries in `android/app/src/main/AndroidManifest.xml` (e.g., `android.permission.POST_NOTIFICATIONS` for Android 13+).
- **iOS:** Enable required capabilities and add `NS*UsageDescription` keys in `ios/Runner/Info.plist` (and ensure `permission_handler` Podfile macros are enabled when needed).

## Usage

```dart
import 'package:sky_permission_handler/sky_permission_handler.dart';

const permissionHandler = PermissionHandler();

final status = await permissionHandler.request(Permission.notification);

if (status.isGranted || status.isProvisional) {
  print('Notifications enabled');
} else if (status.isPermanentlyDenied) {
  await permissionHandler.openSettings();
}
```
