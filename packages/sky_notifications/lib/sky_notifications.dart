/// Reusable push and local notification contracts, models, failures, and
/// Firebase Cloud Messaging + `flutter_local_notifications` implementations.
library;

export 'package:firebase_messaging/firebase_messaging.dart' show RemoteMessage;
export 'package:sky_notifications/src/contracts/local_notification_service.dart';
export 'package:sky_notifications/src/contracts/push_notification_service.dart';
export 'package:sky_notifications/src/failures/notification_failure.dart';
export 'package:sky_notifications/src/impl/firebase_background_handler.dart';
export 'package:sky_notifications/src/impl/firebase_push_notification_service.dart';
export 'package:sky_notifications/src/impl/local_notification_service_impl.dart';
export 'package:sky_notifications/src/models/notification_channel_config.dart';
export 'package:sky_notifications/src/models/notification_importance.dart';
export 'package:sky_notifications/src/models/notification_init_options.dart';
export 'package:sky_notifications/src/models/push_message.dart';
export 'package:sky_permission_handler/sky_permission_handler.dart'
    show PermissionStatus, PermissionStatusGetters;
