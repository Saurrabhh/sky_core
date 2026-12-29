---
name: sky-permission-handler
description: Guidelines on using sky_permission_handler for runtime OS permissions
---

# sky_permission_handler Guidelines

This package wraps `permission_handler` via `PermissionHandler` and re-exports `package:permission_handler/permission_handler.dart`.

## Guidelines & Checklists

### 1. Re-exported `permission_handler` Types
* Import `package:sky_permission_handler/sky_permission_handler.dart` instead of adding `permission_handler` directly to app `pubspec.yaml`.
* `Permission`, `PermissionStatus`, `PermissionStatusGetters`, and `PermissionActions` are all available directly from the barrel export.

### 2. Using `PermissionHandler`
* Bind or instantiate `const PermissionHandler()` and use `request(permission)` and `openSettings()`.
* `request(permission)` handles all `PermissionStatus` variants cleanly, triggers the OS prompt only when `PermissionStatus.denied`, and calls `openSettings()` automatically when resolved status is `PermissionStatus.permanentlyDenied`.
* Use `permission.status`, `permission.isGranted`, and `permission.shouldShowRequestRationale` directly when building custom UI rationale prompts or refreshing state on `AppLifecycleState.resumed`.
