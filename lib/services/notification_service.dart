import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../core/constants/app_constants.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();
  static NotificationService get instance => _instance;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initSettings =
        InitializationSettings(android: androidSettings);

    await _plugin.initialize(initSettings);

    await _createChannels();

    _initialized = true;
  }

Future<void> _createChannels() async {
  final androidPlugin =
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  if (androidPlugin == null) return;

  await androidPlugin.createNotificationChannel(
    const AndroidNotificationChannel(
      AppConstants.notifChannelCriticalId,
      AppConstants.notifChannelCriticalName,
      description: 'High-priority alerts from the data center',
      importance: Importance.max,
      playSound: false,
      enableVibration: true,
      enableLights: true,
      ledColor: Color.fromARGB(255, 255, 0, 0),
    ),
  );

  await androidPlugin.createNotificationChannel(
    const AndroidNotificationChannel(
      AppConstants.notifChannelWarningId,
      AppConstants.notifChannelWarningName,
      description: 'Warning-level alerts from the data center',
      importance: Importance.high,
      playSound: false,
      enableVibration: true,
    ),
  );

  await androidPlugin.createNotificationChannel(
    const AndroidNotificationChannel(
      AppConstants.notifChannelGeneralId,
      AppConstants.notifChannelGeneralName,
      description: 'General informational messages',
      importance: Importance.high,
      playSound: false,
    ),
  );
}
  Future<void> showCriticalAlert({
    required int id,
    required String sender,
    required String body,
  }) async {
    await _plugin.show(
      id,
      '🔴 CRITICAL ALERT from $sender',
      body.length > 100 ? '${body.substring(0, 100)}...' : body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.notifChannelCriticalId,
          AppConstants.notifChannelCriticalName,
          importance: Importance.max,
          priority: Priority.max,
          fullScreenIntent: true,
          autoCancel: true,
          styleInformation: BigTextStyleInformation(body),
          color: const Color.fromARGB(255, 220, 53, 69),
        ),
      ),
      payload: id.toString(),
    );
  }

  Future<void> showWarningAlert({
    required int id,
    required String sender,
    required String body,
  }) async {
    await _plugin.show(
      id,
      '🟡 WARNING from $sender',
      body.length > 100 ? '${body.substring(0, 100)}...' : body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.notifChannelWarningId,
          AppConstants.notifChannelWarningName,
          importance: Importance.high,
          priority: Priority.high,
          autoCancel: true,
          styleInformation: BigTextStyleInformation(body),
          color: const Color.fromARGB(255, 255, 193, 7),
        ),
      ),
      payload: id.toString(),
    );
  }

  Future<void> showGeneralMessage({
    required int id,
    required String sender,
    required String body,
  }) async {
    await _plugin.show(
      id,
      'Message from $sender',
      body.length > 80 ? '${body.substring(0, 80)}...' : body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.notifChannelGeneralId,
          AppConstants.notifChannelGeneralName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          autoCancel: true,
        ),
      ),
      payload: id.toString(),
    );
  }
}