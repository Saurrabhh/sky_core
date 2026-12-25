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
* Prefer `permissionService.requestWithRationale(...)` (or `requestOrFail(...)`) when triggering user-facing permission prompts so rationale dialogs (`onShowRationale`) and settings redirects (`onOpenSettingsPrompt`) stay consistent while keeping UI decoupled.
* By default (`forceRationale: false`), `onShowRationale` only runs when `shouldShowRationale(permission)` is `true` (Android post-denial). Pass `forceRationale: true` when showing an intentional soft pre-prompt before the first OS request (recommended for iOS).
* Re-check status via `permissionService.check(...)` or `permissionService.isGranted(...)` on `AppLifecycleState.resumed` after sending users to OS settings.

### 4. Failure Handling
* `PermissionService` returns `FutureEitherFailure<T>` (`Either<Failure, T>`) and converts `PlatformException` / unexpected exceptions into `PermissionFailure` (`PermissionPlatformFailure`, `UnknownPermissionFailure`).
* Use `permissionService.requestOrFail(...)` when domain/BLoC code wants non-granted statuses (`denied`, `permanentlyDenied`, `restricted`) mapped automatically into `Left(PermissionFailure.*)`.
