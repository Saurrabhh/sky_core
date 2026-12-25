# sky_permission_handler

Generic runtime permission handling package for Sky Core applications, wrapping [`permission_handler`](https://pub.dev/packages/permission_handler) behind Clean Architecture contracts and `Either<Failure, T>` error handling.

## Features

* **Abstracted Service Contract:** `PermissionService` + `PermissionServiceImpl` for checking, requesting, batch-requesting permissions, and opening OS app settings.
* **Direct `permission_handler` Types:** Re-exports `Permission`, `PermissionStatus`, and `PermissionStatusGetters` so apps avoid mirror enum boilerplate and do not need a direct `permission_handler` dependency.
* **Domain Failure Hierarchy:** Sealed `PermissionFailure` hierarchy (`PermissionDeniedFailure`, `PermissionPermanentlyDeniedFailure`, `PermissionRestrictedFailure`, `PermissionPlatformFailure`, `UnknownPermissionFailure`).
* **UI-Agnostic Rationale Flow:** `requestWithRationale` and `requestOrFail` extensions on `PermissionService` handle check -> `shouldShowRationale` (or `forceRationale`) -> OS request -> permanently-denied settings callback without coupling to any UI library.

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

final PermissionService permissionService = const PermissionServiceImpl();

final result = await permissionService.requestWithRationale(
  Permission.notification,
  onShowRationale: () async => true, // Show app rationale dialog
  onOpenSettingsPrompt: () async => true, // Prompt user to open OS settings
);

result.fold(
  (failure) => print('Permission error: ${failure.message}'),
  (status) {
    if (status.isGranted || status.isProvisional) {
      print('Notifications enabled');
    }
  },
);
```
