import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sky_architecture/sky_architecture.dart';
import 'package:sky_permission_handler/src/failures/permission_failure.dart';
import 'package:sky_permission_handler/src/services/permission_service.dart';

/// {@template permission_service_impl}
/// Default implementation of [PermissionService] backed by
/// `permission_handler`.
/// {@endtemplate}
class PermissionServiceImpl implements PermissionService {
  /// {@macro permission_service_impl}
  const PermissionServiceImpl();

  @override
  FutureEitherFailure<PermissionStatus> check(Permission permission) => _guard(
    () => permission.status,
    operation: 'checking permission status',
    permission: permission,
  );

  @override
  FutureEitherFailure<PermissionStatus> request(Permission permission) =>
      _guard(
        () => permission.request(),
        operation: 'requesting permission',
        permission: permission,
      );

  @override
  FutureEitherFailure<Map<Permission, PermissionStatus>> requestMultiple(
    List<Permission> permissions,
  ) async {
    if (permissions.isEmpty) {
      return const Right(<Permission, PermissionStatus>{});
    }

    return _guard(
      () => permissions.request(),
      operation: 'requesting multiple permissions',
    );
  }

  @override
  FutureEitherFailure<bool> isGranted(Permission permission) => _guard(
    () => permission.isGranted,
    operation: 'checking if permission is granted',
    permission: permission,
  );

  @override
  FutureEitherFailure<bool> shouldShowRationale(Permission permission) =>
      _guard(
        () => permission.shouldShowRequestRationale,
        operation: 'checking rationale requirement',
        permission: permission,
      );

  @override
  FutureEitherFailure<bool> openSettings() => _guard(
    openAppSettings,
    operation: 'opening app settings',
  );

  FutureEitherFailure<T> _guard<T>(
    Future<T> Function() action, {
    required String operation,
    Permission? permission,
  }) async {
    try {
      return Right(await action());
    } on PlatformException catch (e) {
      final rawMessage = e.message?.trim();
      final message = (rawMessage != null && rawMessage.isNotEmpty)
          ? rawMessage
          : 'Platform error while $operation.';
      return Left(
        PermissionFailure.platform(
          message: message,
          permission: permission,
          code: e.code,
        ),
      );
    } on Exception catch (e) {
      return Left(
        PermissionFailure.unknown(
          message: 'Unexpected error while $operation: $e',
          permission: permission,
        ),
      );
    }
  }
}
