import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'push_service.dart';

class LocalNotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');

    await _plugin.initialize(
      const InitializationSettings(android: android),
      onDidReceiveNotificationResponse: (details) async {
        await PushService.handleLocalNotificationTap(details.payload);
      },
    );

    const channel = AndroidNotificationChannel(
      'condominus_channel',
      'Condominus',
      description: 'Canal de notificações do app Condominus',
      importance: Importance.max,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  static Future show(String title, String body, {String? payload}) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'condominus_channel',
        'Condominus',
        channelDescription: 'Notificações do aplicativo Condôminus',
        importance: Importance.max,
        priority: Priority.high,
      )
    );

    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }
}
