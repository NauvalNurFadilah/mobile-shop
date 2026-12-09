import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../providers/admin_provider.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String _chartRange = 'daily';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final stats = (admin.dashboard['statistics'] as Map<String, dynamic>?) ?? {};
    final charts = (admin.dashboard['charts'] as Map<String, dynamic>?) ?? {};
    final cols = Responsive.gridColumns(context, mobile: 2, tablet: 4, desktop: 4);

    final cards = [
      _AdminMetric('Total Users', '${stats['total_users'] ?? 0}', Icons.people_alt_rounded, AppColors.primaryPurple),
      _AdminMetric('Total Orders', '${stats['total_orders'] ?? 0}', Icons.receipt_long_rounded, AppColors.info),
      _AdminMetric('Pending Orders', '${stats['pending_orders'] ?? 0}', Icons.hourglass_top_rounded, AppColors.warning),
      _AdminMetric('Processing', '${stats['processing_orders'] ?? 0}', Icons.local_laundry_service_rounded, AppColors.secondaryPurple),
      _AdminMetric('Completed', '${stats['completed_orders'] ?? 0}', Icons.check_circle_rounded, AppColors.success),
      _AdminMetric('Cancelled', '${stats['cancelled_orders'] ?? 0}', Icons.cancel_rounded, AppColors.danger),
      _AdminMetric('Total Revenue', AppFormatters.rupiah(num.tryParse('${stats['total_revenue'] ?? 0}') ?? 0), Icons.payments_rounded, AppColors.success),
      _AdminMetric('Pending Pay', '${stats['pending_payments'] ?? 0}', Icons.account_balance_wallet_outlined, AppColors.warning),
    ];

    final seriesKey = _chartRange == 'weekly'
        ? 'weekly_revenue'
        : _chartRange == 'monthly'
            ? 'monthly_revenue'
            : 'daily_revenue';
    final revenueList = (charts[seriesKey] as List?) ?? [];
    final popularServices = (charts['popular_services'] as List?) ?? [];
    final breakdown = (charts['order_status_breakdown'] as Map<String, dynamic>?) ?? {};
    final totalOrdersCount = stats['total_orders'] ?? 0;
    final isWide = !Responsive.isMobile(context);

    final orderDonutCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Order Statistics', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            SizedBox(
              height: 190,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sectionsSpace: 4,
                      centerSpaceRadius: 52,
                      sections: [
                        _pieSection(breakdown['pending'], AppColors.warning),
                        _pieSection(breakdown['processing'], AppColors.primaryPurple),
                        _pieSection(breakdown['completed'], AppColors.success),
                        _pieSection(breakdown['cancelled'], AppColors.danger),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$totalOrdersCount',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkText)),
                      const Text('Total Orders', style: TextStyle(fontSize: 11, color: AppColors.mutedText)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _BreakdownPill('Pending', '${breakdown['pending'] ?? 0}', AppColors.warning),
                const SizedBox(width: 8),
                _BreakdownPill('Active', '${breakdown['processing'] ?? 0}', AppColors.primaryPurple),
                const SizedBox(width: 8),
                _BreakdownPill('Done', '${breakdown['completed'] ?? 0}', AppColors.success),
              ],
            ),
          ],
        ),
      ),
    );

    final popularCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Popular Services', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            if (popularServices.isEmpty)
              const Text('No service orders yet.')
            else
              ...popularServices.take(6).map((s) {
                final map = s as Map<String, dynamic>;
                final count = (map['count'] as num?)?.toInt() ?? 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.softPurple,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.local_laundry_service_rounded,
                            color: AppColors.primaryPurple, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(map['name'].toString(),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.softPurple,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text('$count orders',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.primaryPurple)),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );

    return RefreshIndicator(
      onRefresh: () => admin.loadDashboard(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.8,
            ),
            itemCount: cards.length,
            itemBuilder: (_, i) {
              final c = cards[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: c.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(c.icon, color: c.color, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              c.label,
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Revenue Analytics', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'daily', label: Text('Daily')),
                          ButtonSegment(value: 'weekly', label: Text('Weekly')),
                          ButtonSegment(value: 'monthly', label: Text('Monthly')),
                        ],
                        selected: {_chartRange},
                        onSelectionChanged: (s) => setState(() => _chartRange = s.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 220,
                    child: revenueList.isEmpty
                        ? const Center(child: Text('No verified revenue data yet.'))
                        : BarChart(
                            BarChartData(
                              borderData: FlBorderData(show: false),
                              gridData: const FlGridData(show: true, drawVerticalLine: false),
                              titlesData: FlTitlesData(
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (val, _) {
                                      final idx = val.toInt();
                                      if (idx < 0 || idx >= revenueList.length) return const SizedBox.shrink();
                                      final item = revenueList[idx] as Map<String, dynamic>;
                                      final raw = (item['date'] ?? item['label'] ?? item['month'] ?? '').toString();
                                      final short = raw.length > 5 ? raw.substring(raw.length - 5) : raw;
                                      return Text(short, style: const TextStyle(fontSize: 10));
                                    },
                                  ),
                                ),
                              ),
                              barGroups: List.generate(revenueList.length, (i) {
                                final item = revenueList[i] as Map<String, dynamic>;
                                final rev = double.tryParse('${item['revenue'] ?? 0}') ?? 0;
                                return BarChartGroupData(
                                  x: i,
                                  barRods: [
                                    BarChartRodData(
                                      toY: rev,
                                      width: 20,
                                      borderRadius: BorderRadius.circular(8),
                                      gradient: AppColors.primaryGradient,
                                    ),
                                  ],
                                );
                              }),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: orderDonutCard),
                const SizedBox(width: 14),
                Expanded(child: popularCard),
              ],
            )
          else ...[
            orderDonutCard,
            const SizedBox(height: 14),
            popularCard,
          ],
        ],
      ),
    );
  }

  PieChartSectionData _pieSection(dynamic countVal, Color color) {
    final val = (countVal as num?)?.toDouble() ?? 0;
    return PieChartSectionData(
      value: val <= 0 ? 0.1 : val,
      color: color,
      title: val > 0 ? '${val.toInt()}' : '',
      radius: 26,
      titleStyle: const TextStyle(color: AppColors.white, fontWeight: FontWeight.w800, fontSize: 11),
    );
  }
}

class _BreakdownPill extends StatelessWidget {
  final String label;
  final String count;
  final Color color;
  const _BreakdownPill(this.label, this.count, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(count, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color)),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.darkText)),
          ],
        ),
      ),
    );
  }
}

class _AdminMetric {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  _AdminMetric(this.label, this.value, this.icon, this.color);
}
