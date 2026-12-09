import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/adaptive_shell.dart';
import '../../providers/auth_provider.dart';
import '../../providers/community_provider.dart';
import '../../providers/laundry_provider.dart';
import '../../providers/notification_provider.dart';
import '../../services/socket_service.dart';
import '../booking/new_booking_screen.dart';
import '../community/community_feed_screen.dart';
import '../notifications/notifications_screen.dart';
import '../payment/payment_history_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';
import '../user/user_orders_screen.dart';
import 'user_dashboard_screen.dart';

class UserMainShell extends StatefulWidget {
  const UserMainShell({super.key});

  @override
  State<UserMainShell> createState() => _UserMainShellState();
}

class _UserMainShellState extends State<UserMainShell> {
  int _tabIndex = 0;
  final SocketService _socketService = SocketService();

  static const _destinations = [
    NavDestinationItem(label: 'Home', icon: Icons.home_outlined, activeIcon: Icons.home_rounded, route: '/user'),
    NavDestinationItem(label: 'Book', icon: Icons.add_circle_outline, activeIcon: Icons.add_circle_rounded, route: '/user/book'),
    NavDestinationItem(label: 'Orders', icon: Icons.local_laundry_service_outlined, activeIcon: Icons.local_laundry_service_rounded, route: '/user/orders'),
    NavDestinationItem(label: 'Payments', icon: Icons.payments_outlined, activeIcon: Icons.payments_rounded, route: '/user/payments'),
    NavDestinationItem(label: 'Community', icon: Icons.groups_outlined, activeIcon: Icons.groups_rounded, route: '/user/community'),
    NavDestinationItem(label: 'Notifications', icon: Icons.notifications_outlined, activeIcon: Icons.notifications_rounded, route: '/user/notifications'),
    NavDestinationItem(label: 'Profile', icon: Icons.person_outline, activeIcon: Icons.person_rounded, route: '/user/profile'),
    NavDestinationItem(label: 'Settings', icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded, route: '/user/settings'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initRealtime());
  }

  Future<void> _initRealtime() async {
    final auth = context.read<AuthProvider>();
    final notif = context.read<NotificationProvider>();
    final laundry = context.read<LaundryProvider>();
    final community = context.read<CommunityProvider>();

    await notif.initLocal();
    await notif.loadNotifications();
    await laundry.loadInitialCatalog();

    final token = await auth.storage.getAccessToken();
    if (token != null && mounted) {
      _socketService.connect(
        apiBaseUrl: auth.apiService.baseUrl,
        accessToken: token,
        onEvent: (event, data) {
          if (!mounted) return;
          if (event == 'new_notification') {
            notif.handleIncomingNotification(data);
          } else if (event == 'order_status_updated' ||
              event == 'order_schedule_updated' ||
              event == 'payment_verified' ||
              event == 'payment_rejected') {
            laundry.loadUserDashboard();
            notif.loadNotifications();
          } else if (event == 'new_comment' || event == 'new_reply' || event == 'new_like') {
            community.loadPosts();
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
      UserDashboardScreen(onNavigateTab: (i) => setState(() => _tabIndex = i)),
      const NewBookingScreen(),
      const UserOrdersScreen(),
      const PaymentHistoryScreen(),
      const CommunityFeedScreen(),
      const NotificationsScreen(),
      const ProfileScreen(),
      SettingsScreen(onNavigateTab: (i) => setState(() => _tabIndex = i)),
    ];

    return AdaptiveShell(
      title: _destinations[_tabIndex].label,
      currentIndex: _tabIndex,
      destinations: _destinations,
      onSelectIndex: (i) => setState(() => _tabIndex = i),
      onCenterActionTap: () => setState(() => _tabIndex = 1),
      unreadNotifications: notif.unreadCount,
      onNotificationTap: () => setState(() => _tabIndex = 5),
      userLabel: '@${auth.user?.username ?? 'user'}',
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
