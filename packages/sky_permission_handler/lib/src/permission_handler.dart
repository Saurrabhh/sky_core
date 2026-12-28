import 'package:permission_handler/permission_handler.dart';

/// {@template permission_handler}
/// Thin wrapper around `permission_handler` handling all [PermissionStatus]
/// outcomes and opening OS app settings.
/// {@endtemplate}
class PermissionHandler {
  /// {@macro permission_handler}
  const PermissionHandler();

  /// Checks the current status of [permission], requests it from the OS when
  /// denied, and handles all [PermissionStatus] outcomes.
  Future<PermissionStatus> request(Permission permission) async {
    final status = await permission.status;

    return switch (status) {
      PermissionStatus.granted ||
      PermissionStatus.provisional ||
      PermissionStatus.limited ||
      PermissionStatus.restricted ||
      PermissionStatus.permanentlyDenied => status,
      PermissionStatus.denied => await permission.request(),
    };
  }

  /// Opens the operating system's settings page for this application.
  Future<bool> openSettings() => openAppSettings();
}
