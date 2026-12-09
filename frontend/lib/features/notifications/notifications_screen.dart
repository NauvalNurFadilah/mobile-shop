import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../providers/notification_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().loadNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<NotificationProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (prov.unreadCount > 0)
            TextButton(
              onPressed: () => prov.markAllRead(),
              child: const Text('Mark All Read'),
            ),
        ],
      ),
      body: prov.isLoading && prov.notifications.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : prov.notifications.isEmpty
              ? const Center(child: Text('No notifications yet.'))
              : RefreshIndicator(
                  onRefresh: () => prov.loadNotifications(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: prov.notifications.length,
                    itemBuilder: (_, i) {
                      final n = prov.notifications[i];
                      return Card(
                        color: n.isRead ? AppColors.white : AppColors.softPurple.withValues(alpha: 0.45),
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: n.isRead ? AppColors.background : AppColors.primaryPurple,
                            child: Icon(
                              Icons.notifications_rounded,
                              color: n.isRead ? AppColors.mutedText : AppColors.white,
                            ),
                          ),
                          title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${n.message}\n${AppFormatters.formatJakartaDateTime(n.createdAt)}'),
                          isThreeLine: true,
                          onTap: () => prov.markRead(n.id),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
