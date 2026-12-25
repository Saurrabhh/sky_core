/// Generic runtime permission handling contracts, failures, and rationale
/// helpers wrapping `permission_handler`.
library;

export 'package:permission_handler/permission_handler.dart'
    show Permission, PermissionStatus, PermissionStatusGetters;

export 'package:sky_permission_handler/src/failures/permission_failure.dart';
export 'package:sky_permission_handler/src/helpers/permission_rationale_helper.dart';
export 'package:sky_permission_handler/src/services/permission_service.dart';
export 'package:sky_permission_handler/src/services/permission_service_impl.dart';
