import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static Future<bool> requestAllPermissions() async {
    final smsStatus = await [
      Permission.sms,
    ].request();

    final notifStatus = await Permission.notification.request();

    final smsGranted = smsStatus[Permission.sms]?.isGranted ?? false;
    final notifGranted = notifStatus.isGranted;

    return smsGranted && notifGranted;
  }

  static Future<bool> isSmsGranted() async =>
      await Permission.sms.isGranted;

  static Future<bool> isNotificationGranted() async =>
      await Permission.notification.isGranted;

  static Future<void> openSettings() async =>
      await openAppSettings();
}