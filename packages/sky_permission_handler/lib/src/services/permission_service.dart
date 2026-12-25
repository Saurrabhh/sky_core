import 'package:permission_handler/permission_handler.dart';
import 'package:sky_architecture/sky_architecture.dart';

/// {@template permission_service}
/// Service contract for checking and requesting runtime OS permissions and
/// opening application settings.
/// {@endtemplate}
abstract interface class PermissionService {
  /// Checks the current [PermissionStatus] for [permission] without prompting
  /// the user.
  FutureEitherFailure<PermissionStatus> check(Permission permission);

  /// Requests [permission] from the operating system and returns the updated
  /// [PermissionStatus].
  FutureEitherFailure<PermissionStatus> request(Permission permission);

  /// Requests multiple [permissions] and returns a map of each [Permission] to
  /// its resulting [PermissionStatus].
  FutureEitherFailure<Map<Permission, PermissionStatus>> requestMultiple(
    List<Permission> permissions,
  );

  /// Returns `true` if [permission] is currently granted.
  FutureEitherFailure<bool> isGranted(Permission permission);

  /// Returns `true` if the OS recommends showing a permission rationale before
  /// requesting [permission] again (Android only; returns `false` on iOS).
  FutureEitherFailure<bool> shouldShowRationale(Permission permission);

  /// Opens the operating system's settings page for this application.
  ///
  /// Returns `true` if the settings page could be opened, `false` otherwise.
  FutureEitherFailure<bool> openSettings();
}
