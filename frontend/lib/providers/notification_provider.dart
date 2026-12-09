import 'package:flutter/material.dart';
import '../models/notification_model.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  final ApiService apiService;
  late final NotificationService _service;

  NotificationProvider(this.apiService) {
    _service = NotificationService(apiService);
  }

  List<NotificationModel> notifications = [];
  int unreadCount = 0;
  bool isLoading = false;

  Future<void> initLocal() => _service.initLocalNotifications();

  Future<void> loadNotifications() async {
    isLoading = true;
    notifyListeners();
    try {
      final res = await _service.getNotifications();
      notifications = res['notifications'] as List<NotificationModel>;
      unreadCount = res['unread_count'] as int;
    } catch (_) {
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markRead(int id) async {
    try {
      await _service.markRead(id);
      await loadNotifications();
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    try {
      await _service.markAllRead();
      await loadNotifications();
    } catch (_) {}
  }

  void handleIncomingNotification(dynamic payload) {
    if (payload is Map<String, dynamic>) {
      final model = NotificationModel.fromJson(payload);
      notifications.insert(0, model);
      unreadCount += 1;
      _service.showLocalAlert(model.title, model.message);
      notifyListeners();
    }
  }
}
