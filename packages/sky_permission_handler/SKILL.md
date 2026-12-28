---
name: sky-permission-handler
description: Guidelines on using sky_permission_handler for runtime OS permissions
---

# sky_permission_handler Guidelines

This package wraps `permission_handler` behind `sky_architecture` Clean Architecture contracts (`PermissionService` + `PermissionServiceImpl`) and `Either<Failure, T>` results.

## Guidelines & Checklists

### 1. Re-exported `permission_handler` Types
* Always import `package:sky_permission_handler/sky_permission_handler.dart` instead of adding `permission_handler` directly to app `pubspec.yaml`.
* The barrel file re-exports `Permission`, `PermissionStatus`, and `PermissionStatusGetters` (import `package:sky_architecture/sky_architecture.dart` separately when needed).

### 2. Service Interface & DI Binding
* Always depend on `PermissionService` in repositories, use cases, and coordinators; bind `const PermissionServiceImpl()` in your DI module (e.g., `@lazySingleton`).
* Do not call `Permission.*.request()` or `openAppSettings()` directly outside `PermissionServiceImpl`.

### 3. Rationale & Permanently-Denied Flow
* Check `permissionService.check(permission)` before prompting, and use `permissionService.shouldShowRationale(permission)` when deciding whether to display an app-specific rationale dialog before calling `permissionService.request(permission)`.
* When `status.isPermanentlyDenied` (or Android OS cannot re-prompt), direct users via `permissionService.openSettings()`.
* Re-check status via `permissionService.check(...)` or `permissionService.isGranted(...)` on `AppLifecycleState.resumed` after sending users to OS settings.

### 4. Failure Handling
* `PermissionService` returns `FutureEitherFailure<T>` (`Either<Failure, T>`) and converts `PlatformException` / unexpected exceptions into `PermissionFailure` (`PermissionPlatformFailure`, `UnknownPermissionFailure`).
