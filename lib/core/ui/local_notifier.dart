import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Notifikasi sistem Android (muncul di bilah notifikasi HP/emulator).
class LocalNotifier {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static const _channel = AndroidNotificationDetails(
    'fixnear_updates',
    'Pembaruan FixNear',
    channelDescription: 'Pesanan, pesan, dan promo',
    importance: Importance.high,
    priority: Priority.high,
  );

  static Future<void> init() async {
    await _plugin.initialize(
      const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    // Android 13+ meminta izin saat runtime.
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static Future<void> show(int id, String title, String body) =>
      _plugin.show(id, title, body, const NotificationDetails(android: _channel));
}
