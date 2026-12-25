import 'package:permission_handler/permission_handler.dart';
import 'package:sky_architecture/sky_architecture.dart';

/// {@template permission_failure}
/// Base sealed failure class for all runtime permission errors.
/// {@endtemplate}
sealed class PermissionFailure extends Failure {
  /// {@macro permission_failure}
  const PermissionFailure({
    required super.message,
    this.permission,
    super.code,
  });

  /// {@macro permission_denied_failure}
  const factory PermissionFailure.denied({
    required String message,
    Permission? permission,
    String? code,
  }) = PermissionDeniedFailure._;

  /// {@macro permission_permanently_denied_failure}
  const factory PermissionFailure.permanentlyDenied({
    required String message,
    Permission? permission,
    String? code,
  }) = PermissionPermanentlyDeniedFailure._;

  /// {@macro permission_restricted_failure}
  const factory PermissionFailure.restricted({
    required String message,
    Permission? permission,
    String? code,
  }) = PermissionRestrictedFailure._;

  /// {@macro permission_platform_failure}
  const factory PermissionFailure.platform({
    required String message,
    Permission? permission,
    String? code,
  }) = PermissionPlatformFailure._;

  /// {@macro unknown_permission_failure}
  const factory PermissionFailure.unknown({
    required String message,
    Permission? permission,
    String? code,
  }) = UnknownPermissionFailure._;

  /// The [Permission] associated with this failure, if applicable.
  final Permission? permission;

  @override
  List<Object?> get props => [...super.props, permission];
}

/// {@template permission_denied_failure}
/// Failure returned when the user denies a required permission.
/// {@endtemplate}
class PermissionDeniedFailure extends PermissionFailure {
  /// {@macro permission_denied_failure}
  const PermissionDeniedFailure._({
    required super.message,
    super.permission,
    super.code,
  });
}

/// {@template permission_permanently_denied_failure}
/// Failure returned when a permission is permanently denied and must be
/// enabled from OS app settings.
/// {@endtemplate}
class PermissionPermanentlyDeniedFailure extends PermissionFailure {
  /// {@macro permission_permanently_denied_failure}
  const PermissionPermanentlyDeniedFailure._({
    required super.message,
    super.permission,
    super.code,
  });
}

/// {@template permission_restricted_failure}
/// Failure returned when the OS restricts access to a permission (for example,
/// parental controls or enterprise policy).
/// {@endtemplate}
class PermissionRestrictedFailure extends PermissionFailure {
  /// {@macro permission_restricted_failure}
  const PermissionRestrictedFailure._({
    required super.message,
    super.permission,
    super.code,
  });
}

/// {@template permission_platform_failure}
/// Failure returned when the underlying platform channel throws a
/// `PlatformException` during a permission operation.
/// {@endtemplate}
class PermissionPlatformFailure extends PermissionFailure {
  /// {@macro permission_platform_failure}
  const PermissionPlatformFailure._({
    required super.message,
    super.permission,
    super.code,
  });
}

/// {@template unknown_permission_failure}
/// Failure returned when an unexpected error occurs during a permission
/// operation.
/// {@endtemplate}
class UnknownPermissionFailure extends PermissionFailure {
  /// {@macro unknown_permission_failure}
  const UnknownPermissionFailure._({
    required super.message,
    super.permission,
    super.code,
  });
}
