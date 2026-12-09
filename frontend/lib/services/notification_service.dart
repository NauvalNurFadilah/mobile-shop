import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/notification_model.dart';
import 'api_service.dart';

class NotificationService {
  final ApiService _api;
  final FlutterLocalNotificationsPlugin _localPlugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  NotificationService(this._api);

  Future<void> initLocalNotifications() async {
    if (_initialized || kIsWeb) return;
    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings();
      const linuxSettings = LinuxInitializationSettings(defaultActionName: 'Open notification');
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
        linux: linuxSettings,
      );
      await _localPlugin.initialize(settings);
      _initialized = true;
    } catch (_) {
      // Safe fallback on unsupported desktop/headless targets
    }
  }

  Future<void> showLocalAlert(String title, String body) async {
    if (kIsWeb || !_initialized) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'cinax_updates',
          'DEMO CINAX Updates',
          channelDescription: 'Real-time laundry order, payment, and community updates',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );
      await _localPlugin.show(
        DateTime.now().millisecondsSinceEpoch % 100000,
        title,
        body,
        details,
      );
    } catch (_) {}
  }

  Future<Map<String, dynamic>> getNotifications() async {
    final res = await _api.get('/notifications');
    final list = (res['data']['notifications'] as List)
        .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final unread = (res['data']['unread_count'] as num?)?.toInt() ?? 0;
    return {'notifications': list, 'unread_count': unread};
  }

  Future<void> markRead(int id) => _api.put('/notifications/$id/read');

  Future<void> markAllRead() => _api.put('/notifications/read-all');
}
