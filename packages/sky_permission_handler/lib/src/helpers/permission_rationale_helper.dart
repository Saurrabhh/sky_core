import 'package:permission_handler/permission_handler.dart';
import 'package:sky_architecture/sky_architecture.dart';
import 'package:sky_permission_handler/src/failures/permission_failure.dart';
import 'package:sky_permission_handler/src/services/permission_service.dart';

/// Callback invoked to display UI prompts (such as rationale or settings
/// dialogs) before proceeding with a permission action.
///
/// Return `true` to continue, or `false` to abort.
typedef PermissionPromptCallback = Future<bool> Function();

/// Convenience rationale, settings-redirect, and failure-mapping flows built
/// on top of [PermissionService].
extension PermissionServiceRationaleX on PermissionService {
  /// Checks [permission] and guides the caller through a standard permission
  /// request lifecycle:
  ///
  /// 1. If already granted, provisional, or limited, returns the status
  ///    immediately without prompting.
  /// 2. If restricted by OS policy, returns the status immediately.
  /// 3. If permanently denied, invokes [onOpenSettingsPrompt] (when provided)
  ///    and opens app settings if it returns `true`.
  /// 4. If denied, invokes [onShowRationale] when `shouldShowRationale` is
  ///    `true` (or unconditionally if [forceRationale] is `true`). If
  ///    [onShowRationale] returns `false`, returns the current denied status
  ///    without triggering the OS dialog. Otherwise requests [permission], and
  ///    invokes[onOpenSettingsPrompt] if the request transitions to permanently
  ///    denied.
  FutureEitherFailure<PermissionStatus> requestWithRationale(
    Permission permission, {
    PermissionPromptCallback? onShowRationale,
    PermissionPromptCallback? onOpenSettingsPrompt,
    bool forceRationale = false,
  }) async {
    final checkResult = await check(permission);
    final PermissionStatus currentStatus;
    switch (checkResult) {
      case Left(:final value):
        return Left(value);
      case Right(:final value):
        currentStatus = value;
    }

    if (currentStatus.isGranted ||
        currentStatus.isProvisional ||
        currentStatus.isLimited ||
        currentStatus.isRestricted) {
      return Right(currentStatus);
    }

    if (currentStatus.isPermanentlyDenied) {
      final settingsFailure = await _maybeOpenSettings(onOpenSettingsPrompt);
      if (settingsFailure != null) {
        return Left(settingsFailure);
      }
      return Right(currentStatus);
    }

    if (onShowRationale != null) {
      var shouldDisplay = forceRationale;
      if (!shouldDisplay) {
        final rationaleResult = await shouldShowRationale(permission);
        switch (rationaleResult) {
          case Left(:final value):
            return Left(value);
          case Right(:final value):
            shouldDisplay = value;
        }
      }

      if (shouldDisplay) {
        final shouldProceed = await onShowRationale();
        if (!shouldProceed) {
          return Right(currentStatus);
        }
      }
    }

    final requestResult = await request(permission);
    final PermissionStatus updatedStatus;
    switch (requestResult) {
      case Left(:final value):
        return Left(value);
      case Right(:final value):
        updatedStatus = value;
    }

    if (updatedStatus.isPermanentlyDenied) {
      final settingsFailure = await _maybeOpenSettings(onOpenSettingsPrompt);
      if (settingsFailure != null) {
        return Left(settingsFailure);
      }
    }

    return Right(updatedStatus);
  }

  /// Runs [requestWithRationale] and maps any non-granted [PermissionStatus]
  /// (`denied`, `permanentlyDenied`, `restricted`) into its corresponding
  /// [PermissionFailure] on the `Left` side.
  FutureEitherFailure<PermissionStatus> requestOrFail(
    Permission permission, {
    PermissionPromptCallback? onShowRationale,
    PermissionPromptCallback? onOpenSettingsPrompt,
    bool forceRationale = false,
  }) async {
    final result = await requestWithRationale(
      permission,
      onShowRationale: onShowRationale,
      onOpenSettingsPrompt: onOpenSettingsPrompt,
      forceRationale: forceRationale,
    );

    return switch (result) {
      Left(:final value) => Left(value),
      Right(:final value) => switch (value) {
        PermissionStatus.granted ||
        PermissionStatus.provisional ||
        PermissionStatus.limited => Right(value),
        PermissionStatus.denied => Left(
          PermissionFailure.denied(
            message: 'Permission was denied.',
            permission: permission,
          ),
        ),
        PermissionStatus.permanentlyDenied => Left(
          PermissionFailure.permanentlyDenied(
            message: 'Permission is permanently denied.',
            permission: permission,
          ),
        ),
        PermissionStatus.restricted => Left(
          PermissionFailure.restricted(
            message: 'Permission is restricted.',
            permission: permission,
          ),
        ),
      },
    };
  }

  Future<Failure?> _maybeOpenSettings(
    PermissionPromptCallback? onOpenSettingsPrompt,
  ) async {
    if (onOpenSettingsPrompt == null) {
      return null;
    }

    final shouldOpen = await onOpenSettingsPrompt();
    if (!shouldOpen) {
      return null;
    }

    final settingsResult = await openSettings();
    return switch (settingsResult) {
      Left(:final value) => value,
      Right() => null,
    };
  }
}
