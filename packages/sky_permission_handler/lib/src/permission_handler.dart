import 'package:permission_handler/permission_handler.dart';

/// {@template permission_handler}
/// Thin wrapper around `permission_handler` handling all [PermissionStatus]
/// outcomes and opening OS app settings when permanently denied.
/// {@endtemplate}
class PermissionHandler {
  /// {@macro permission_handler}
  const PermissionHandler();

  /// Checks the current status of [permission], requests it from the OS when
  /// denied, and opens OS app settings if permanently denied.
  Future<PermissionStatus> request(Permission permission) async {
    final status = await permission.status;

    final resolvedStatus = switch (status) {
      PermissionStatus.granted ||
      PermissionStatus.provisional ||
      PermissionStatus.limited ||
      PermissionStatus.restricted ||
      PermissionStatus.permanentlyDenied => status,
      PermissionStatus.denied => await permission.request(),
    };

    if (resolvedStatus.isPermanentlyDenied) {
      await openSettings();
    }

    return resolvedStatus;
  }

  /// Opens the operating system's settings page for this application.
  Future<bool> openSettings() => openAppSettings();
}
