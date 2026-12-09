import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/cinax_avatar.dart';
import '../../core/widgets/cinax_logo.dart';
import '../../core/widgets/status_badge.dart';
import '../../providers/auth_provider.dart';
import '../../providers/laundry_provider.dart';

class UserDashboardScreen extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;
  const UserDashboardScreen({super.key, required this.onNavigateTab});

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LaundryProvider>().loadUserDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final laundry = context.watch<LaundryProvider>();
    final stats = (laundry.userDashboard['statistics'] as Map<String, dynamic>?) ?? {};
    final user = auth.user;

    final operations = [
      _OpTile('Book Wash', Icons.add_box_rounded, const Color(0xFF7055E8), () => widget.onNavigateTab(1)),
      _OpTile('My Orders', Icons.local_laundry_service_rounded, const Color(0xFF3B82F6), () => widget.onNavigateTab(2)),
      _OpTile('Pay QRIS', Icons.qr_code_scanner_rounded, const Color(0xFF22C55E), () => widget.onNavigateTab(3)),
      _OpTile('Community', Icons.groups_rounded, const Color(0xFFF59E0B), () => widget.onNavigateTab(4)),
      _OpTile('Alerts', Icons.notifications_active_rounded, const Color(0xFFEC4899), () => widget.onNavigateTab(5)),
      _OpTile('Profile', Icons.person_rounded, const Color(0xFF8B5CF6), () => widget.onNavigateTab(6)),
      _OpTile('Settings', Icons.settings_rounded, const Color(0xFF14B8A6), () => widget.onNavigateTab(7)),
      _OpTile('Express', Icons.bolt_rounded, const Color(0xFFEF4444), () => widget.onNavigateTab(1)),
    ];

    final statItems = [
      _StatData('Total Orders', '${stats['total_orders'] ?? 0}', Icons.receipt_long_rounded, AppColors.primaryPurple),
      _StatData('Active Orders', '${stats['active_orders'] ?? 0}', Icons.local_laundry_service_rounded, AppColors.info),
      _StatData('Completed', '${stats['completed_orders'] ?? 0}', Icons.check_circle_rounded, AppColors.success),
      _StatData('Total Clothes', '${stats['total_clothes'] ?? 0} pcs', Icons.checkroom_rounded, AppColors.secondaryPurple),
      _StatData('Total Weight', '${stats['total_weight_kg'] ?? 0} KG', Icons.scale_rounded, Colors.teal),
      _StatData('Pending Pay', '${stats['pending_payments'] ?? 0}', Icons.pending_actions_rounded, AppColors.warning),
      _StatData('Paid Orders', '${stats['completed_payments'] ?? 0}', Icons.verified_rounded, AppColors.success),
    ];

    final cols = Responsive.gridColumns(context, mobile: 2, tablet: 4, desktop: 4);

    return RefreshIndicator(
      onRefresh: () => laundry.loadUserDashboard(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Top greeting row matching reference screenshot
          Row(
            children: [
              CinaxAvatar(
                photoPath: user?.profilePhoto,
                apiBaseUrl: auth.apiService.baseUrl,
                fallbackName: user?.fullName ?? 'C',
                radius: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Welcome back,', style: TextStyle(color: AppColors.mutedText, fontSize: 13)),
                    Text(
                      user?.fullName ?? 'Customer',
                      style: const TextStyle(
                        color: AppColors.darkText,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onNavigateTab(6),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Profile'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Glossy Purple VIP Card matching reference row 3 col 2
          Container(
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryPurple.withValues(alpha: 0.30),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Stack(
                children: [
                  Positioned(
                    right: -35,
                    top: -35,
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.white.withValues(alpha: 0.10),
                      ),
                    ),
                  ),
                  Positioned(
                    left: -25,
                    bottom: -45,
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.white.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const CinaxLogo(size: 34, inverted: true),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'CINAX CARE PASS',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                        letterSpacing: 1.1,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '@${user?.username ?? 'member'}',
                                      style: const TextStyle(
                                        color: AppColors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'VIP MEMBER',
                                style: TextStyle(
                                  color: AppColors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Active Laundry Orders',
                                      style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${stats['active_orders'] ?? 0} Active • ${stats['total_clothes'] ?? 0} Pieces',
                                    style: const TextStyle(
                                      color: AppColors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.white,
                                foregroundColor: AppColors.primaryPurple,
                              ),
                              onPressed: () => widget.onNavigateTab(1),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('New Booking'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          // Operations grid matching reference design
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Operations', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              TextButton(
                onPressed: () => widget.onNavigateTab(2),
                child: const Text('See All Orders'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: Responsive.isMobile(context) ? 4 : 8,
              crossAxisSpacing: 10,
              mainAxisSpacing: 12,
              childAspectRatio: 0.9,
            ),
            itemCount: operations.length,
            itemBuilder: (_, i) {
              final op = operations[i];
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: op.onTap,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: op.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(op.icon, color: op.color, size: 25),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      op.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.darkText),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          const Text('Laundry Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.85,
            ),
            itemCount: statItems.length,
            itemBuilder: (_, i) {
              final item = statItems[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: item.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(item.icon, color: item.color, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          const Text('Recent Activity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (laundry.orders.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No orders yet. Tap "New Booking" to schedule your first laundry pickup!')),
              ),
            )
          else
            ...laundry.orders.take(5).map(
                  (order) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      onTap: () => context.push('/tracking/${order.id}'),
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.softPurple,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.local_laundry_service_rounded, color: AppColors.primaryPurple),
                      ),
                      title: Text('${order.orderCode} • ${order.service?.name ?? 'Laundry'}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${order.totalClothes} pcs • ${order.weightKg} KG'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            AppFormatters.rupiah(order.totalPrice),
                            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primaryPurple),
                          ),
                          const SizedBox(height: 4),
                          StatusBadge(label: order.status),
                        ],
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _OpTile {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  _OpTile(this.label, this.icon, this.color, this.onTap);
}

class _StatData {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  _StatData(this.label, this.value, this.icon, this.color);
}
