import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/adaptive_shell.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../services/socket_service.dart';
import '../admin/admin_dashboard_screen.dart';
import '../admin/admin_orders_screen.dart';
import '../admin/admin_payments_qr_screen.dart';
import '../admin/admin_revenue_reports_screen.dart';
import '../admin/admin_services_screen.dart';
import '../admin/admin_users_screen.dart';
import '../community/community_feed_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';

class AdminMainShell extends StatefulWidget {
  const AdminMainShell({super.key});

  @override
  State<AdminMainShell> createState() => _AdminMainShellState();
}

class _AdminMainShellState extends State<AdminMainShell> {
  int _tabIndex = 0;
  final SocketService _socketService = SocketService();

  static const _destinations = [
    NavDestinationItem(label: 'Dashboard', icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, route: '/admin'),
    NavDestinationItem(label: 'Orders', icon: Icons.local_laundry_service_outlined, activeIcon: Icons.local_laundry_service_rounded, route: '/admin/orders'),
    NavDestinationItem(label: 'Users', icon: Icons.people_outline, activeIcon: Icons.people_rounded, route: '/admin/users'),
    NavDestinationItem(label: 'Services', icon: Icons.design_services_outlined, activeIcon: Icons.design_services_rounded, route: '/admin/services'),
    NavDestinationItem(label: 'Payments & QR', icon: Icons.qr_code_2_outlined, activeIcon: Icons.qr_code_2_rounded, route: '/admin/payments'),
    NavDestinationItem(label: 'Community', icon: Icons.groups_outlined, activeIcon: Icons.groups_rounded, route: '/admin/community'),
    NavDestinationItem(label: 'Revenue & Reports', icon: Icons.bar_chart_outlined, activeIcon: Icons.bar_chart_rounded, route: '/admin/revenue'),
    NavDestinationItem(label: 'Notifications', icon: Icons.notifications_outlined, activeIcon: Icons.notifications_rounded, route: '/admin/notifications'),
    NavDestinationItem(label: 'Profile', icon: Icons.person_outline, activeIcon: Icons.person_rounded, route: '/admin/profile'),
    NavDestinationItem(label: 'Settings', icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded, route: '/admin/settings'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initRealtime());
  }

  Future<void> _initRealtime() async {
    final auth = context.read<AuthProvider>();
    final notif = context.read<NotificationProvider>();
    final admin = context.read<AdminProvider>();

    await notif.initLocal();
    await notif.loadNotifications();

    final token = await auth.storage.getAccessToken();
    if (token != null && mounted) {
      _socketService.connect(
        apiBaseUrl: auth.apiService.baseUrl,
        accessToken: token,
        onEvent: (event, data) {
          if (!mounted) return;
          if (event == 'new_notification') {
            notif.handleIncomingNotification(data);
          } else if (event == 'order_created' ||
              event == 'order_status_updated' ||
              event == 'payment_verified') {
            admin.loadDashboard();
            admin.loadOrders();
            admin.loadPayments();
          }
        },
      );
    }
  }

  @override
  void dispose() {
    _socketService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final notif = context.watch<NotificationProvider>();

    final screens = [
      const AdminDashboardScreen(),
      const AdminOrdersScreen(),
      const AdminUsersScreen(),
      const AdminServicesScreen(),
      const AdminPaymentsQrScreen(),
      const CommunityFeedScreen(),
      const AdminRevenueReportsScreen(),
      const NotificationsScreen(),
      const ProfileScreen(),
      SettingsScreen(onNavigateTab: (i) => setState(() => _tabIndex = i)),
    ];

    return AdaptiveShell(
      title: 'Admin • ${_destinations[_tabIndex].label}',
      currentIndex: _tabIndex,
      destinations: _destinations,
      onSelectIndex: (i) => setState(() => _tabIndex = i),
      unreadNotifications: notif.unreadCount,
      onNotificationTap: () => setState(() => _tabIndex = 7),
      userLabel: '${auth.user?.role.toUpperCase()} (@${auth.user?.username ?? 'admin'})',
      onLogout: () async {
        _socketService.disconnect();
        await auth.logout();
        if (context.mounted) context.go('/login');
      },
      body: IndexedStack(
        index: _tabIndex,
        children: screens,
      ),
    );
  }
}
