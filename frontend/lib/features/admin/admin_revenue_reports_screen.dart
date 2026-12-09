import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/toast_helper.dart';
import '../../providers/admin_provider.dart';
import '../../providers/laundry_provider.dart';

class AdminRevenueReportsScreen extends StatefulWidget {
  const AdminRevenueReportsScreen({super.key});

  @override
  State<AdminRevenueReportsScreen> createState() => _AdminRevenueReportsScreenState();
}

class _AdminRevenueReportsScreenState extends State<AdminRevenueReportsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();
  final _bizNameCtrl = TextEditingController();
  final _bizAddrCtrl = TextEditingController();
  final _bizHoursCtrl = TextEditingController();
  final _deliveryFeeCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final admin = context.read<AdminProvider>();
      final laundry = context.read<LaundryProvider>();
      await Future.wait([
        admin.loadRevenue(),
        admin.loadReports(),
        laundry.loadInitialCatalog(),
      ]);
      final loc = laundry.businessLocation;
      if (loc != null && mounted) {
        _bizNameCtrl.text = loc.businessName;
        _bizAddrCtrl.text = loc.address;
        _bizHoursCtrl.text = loc.businessHours;
        _deliveryFeeCtrl.text = '${loc.baseDeliveryFee.toInt()}';
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    _bizNameCtrl.dispose();
    _bizAddrCtrl.dispose();
    _bizHoursCtrl.dispose();
    _deliveryFeeCtrl.dispose();
    super.dispose();
  }

  Future<void> _exportCsv() async {
    try {
      final csv = await context.read<AdminProvider>().adminService.exportRevenueCsv();
      await Clipboard.setData(ClipboardData(text: csv));
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Revenue CSV Report (Copied to Clipboard)'),
          content: SingleChildScrollView(child: SelectableText(csv)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ],
        ),
      );
    } catch (e) {
      if (mounted) ToastHelper.showError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final summary = (admin.revenueReport['summary'] as Map<String, dynamic>?) ?? {};
    final txs = (admin.revenueReport['transactions'] as List?) ?? [];

    return Column(
      children: [
        Container(
          color: AppColors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: AppColors.primaryPurple,
            indicatorColor: AppColors.primaryPurple,
            tabs: const [
              Tab(text: 'Revenue'),
              Tab(text: 'Community Reports'),
              Tab(text: 'Business Location'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Revenue
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _RevChip('Total Revenue', AppFormatters.rupiah(num.tryParse('${summary['total_revenue'] ?? 0}') ?? 0)),
                      _RevChip('Today', AppFormatters.rupiah(num.tryParse('${summary['today_revenue'] ?? 0}') ?? 0)),
                      _RevChip('Weekly', AppFormatters.rupiah(num.tryParse('${summary['weekly_revenue'] ?? 0}') ?? 0)),
                      _RevChip('Monthly', AppFormatters.rupiah(num.tryParse('${summary['monthly_revenue'] ?? 0}') ?? 0)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onSubmitted: (v) => admin.loadRevenue(search: v.trim()),
                          decoration: const InputDecoration(
                            hintText: 'Search transaction ref or order...',
                            prefixIcon: Icon(Icons.search),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: _exportCsv,
                        icon: const Icon(Icons.download_rounded),
                        label: const Text('Export CSV'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...txs.map((t) {
                    final map = t as Map<String, dynamic>;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text('${map['transaction_ref']} • ${map['method_code']}',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(AppFormatters.formatJakartaDateTime(map['paid_at'] ?? map['created_at'])),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(AppFormatters.rupiah(num.tryParse('${map['amount']}') ?? 0),
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                            StatusBadge(label: map['status'].toString()),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
              // Tab 2: Community Reports
              ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: admin.communityReports.length,
                itemBuilder: (_, i) {
                  final r = admin.communityReports[i] as Map<String, dynamic>;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text('${r['target_type'].toString().toUpperCase()} #${r['target_id']} • ${r['reason']}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('Status: ${r['status']}'),
                      trailing: Wrap(
                        spacing: 6,
                        children: [
                          TextButton(
                            onPressed: () async {
                              await admin.adminService.resolveReport(r['id'] as int, status: 'dismissed');
                              await admin.loadReports();
                            },
                            child: const Text('Dismiss'),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                            onPressed: () async {
                              await admin.adminService.resolveReport(r['id'] as int,
                                  status: 'resolved', hideContent: true);
                              await admin.loadReports();
                            },
                            child: const Text('Hide Content'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              // Tab 3: Business Location & Hours
              ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('Laundry Business Location & Hours',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 14),
                          TextField(controller: _bizNameCtrl, decoration: const InputDecoration(labelText: 'Business Name')),
                          const SizedBox(height: 12),
                          TextField(controller: _bizAddrCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Business Address')),
                          const SizedBox(height: 12),
                          TextField(controller: _bizHoursCtrl, decoration: const InputDecoration(labelText: 'Business Hours')),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _deliveryFeeCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Base Delivery Fee (Rp)'),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton(
                            onPressed: () async {
                              await admin.adminService.updateBusinessLocation({
                                'business_name': _bizNameCtrl.text.trim(),
                                'address': _bizAddrCtrl.text.trim(),
                                'business_hours': _bizHoursCtrl.text.trim(),
                                'base_delivery_fee': double.tryParse(_deliveryFeeCtrl.text) ?? 5000,
                              });
                              if (context.mounted) {
                                ToastHelper.showSuccess(context, 'Business location & hours saved!');
                              }
                            },
                            child: const Text('Save Business Settings'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RevChip extends StatelessWidget {
  final String label;
  final String value;
  const _RevChip(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.mutedText)),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primaryPurple)),
        ],
      ),
    );
  }
}
