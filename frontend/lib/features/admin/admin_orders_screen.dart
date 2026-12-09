import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/toast_helper.dart';
import '../../models/order_model.dart';
import '../../providers/admin_provider.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  static const List<String> _statuses = [
    'Pending',
    'Confirmed',
    'Laundry Received',
    'Washing',
    'Drying',
    'Ironing',
    'Quality Checking',
    'Ready for Pickup',
    'Out for Delivery',
    'Completed',
    'Cancelled',
  ];

  final _searchCtrl = TextEditingController();
  String _filterStatus = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadOrders();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showUpdateOrderDialog(OrderModel order) async {
    String selectedStatus = order.status;
    final notesCtrl = TextEditingController(text: order.adminNotes ?? '');
    final scheduleCtrl = TextEditingController(text: order.deliverySchedule ?? '');
    final estDate = order.estimatedCompletionAt?.toUtc().add(const Duration(hours: 7)) ??
        DateTime.now().toUtc().add(const Duration(hours: 31));
    final estCtrl = TextEditingController(text: estDate.toIso8601String().substring(0, 16));

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Manage ${order.orderCode}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedStatus,
                  decoration: const InputDecoration(labelText: 'Laundry Status'),
                  items: _statuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setDialogState(() => selectedStatus = v ?? selectedStatus),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: estCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Estimated Completion (YYYY-MM-DDTHH:MM)',
                    helperText: 'Asia/Jakarta (WIB)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: scheduleCtrl,
                  decoration: const InputDecoration(labelText: 'Delivery Schedule'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Admin / Processing Notes'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final admin = context.read<AdminProvider>();
                try {
                  final isoEst = '${estCtrl.text.trim()}:00+07:00';
                  await admin.adminService.updateOrderStatus(
                    order.id,
                    status: selectedStatus,
                    notes: notesCtrl.text.trim(),
                    estimatedCompletionAt: isoEst,
                  );
                  await admin.adminService.updateOrderSchedule(
                    order.id,
                    estimatedCompletionAt: isoEst,
                    deliverySchedule: scheduleCtrl.text.trim(),
                    processingNotes: notesCtrl.text.trim(),
                  );
                  await admin.loadOrders(status: _filterStatus, search: _searchCtrl.text.trim());
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) ToastHelper.showSuccess(context, 'Order ${order.orderCode} updated & user notified!');
                } catch (e) {
                  if (mounted) ToastHelper.showError(context, e.toString());
                }
              },
              child: const Text('Save & Notify'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onSubmitted: (v) => admin.loadOrders(status: _filterStatus, search: v.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Search Order ID or Customer...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              DropdownButton<String>(
                value: _filterStatus,
                items: [
                  const DropdownMenuItem(value: '', child: Text('All Statuses')),
                  ..._statuses.map((s) => DropdownMenuItem(value: s, child: Text(s))),
                ],
                onChanged: (v) {
                  setState(() => _filterStatus = v ?? '');
                  admin.loadOrders(status: _filterStatus, search: _searchCtrl.text.trim());
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: admin.isLoading && admin.orders.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: admin.orders.length,
                  itemBuilder: (_, i) {
                    final o = admin.orders[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${o.orderCode} • ${o.customerName}',
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                StatusBadge(label: o.status),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${o.service?.name ?? ''} • ${o.totalClothes} pcs • ${o.weightKg} KG • ${AppFormatters.rupiah(o.totalPrice)}',
                              style: const TextStyle(color: AppColors.mutedText),
                            ),
                            Text(
                              'Payment: ${o.latestPaymentStatus} • Est: ${AppFormatters.formatJakartaDateTime(o.estimatedCompletionAt)}',
                              style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              children: [
                                if (o.status == 'Pending')
                                  ElevatedButton(
                                    onPressed: () async {
                                      await admin.adminService.updateOrderStatus(o.id, status: 'Confirmed');
                                      await admin.loadOrders();
                                    },
                                    child: const Text('Accept Order'),
                                  ),
                                if (o.status == 'Pending')
                                  OutlinedButton(
                                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                                    onPressed: () async {
                                      await admin.adminService.updateOrderStatus(o.id, status: 'Cancelled', notes: 'Rejected by admin');
                                      await admin.loadOrders();
                                    },
                                    child: const Text('Reject'),
                                  ),
                                OutlinedButton.icon(
                                  onPressed: () => _showUpdateOrderDialog(o),
                                  icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                                  label: const Text('Status & Schedule'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
