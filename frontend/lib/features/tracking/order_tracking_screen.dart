import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/order_model.dart';
import '../../providers/laundry_provider.dart';

class OrderTrackingScreen extends StatefulWidget {
  final int orderId;
  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  static const List<String> _timelineSteps = [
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
  ];

  OrderModel? _order;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final order = await context.read<LaundryProvider>().orderService.getOrderDetail(widget.orderId);
      if (mounted) {
        setState(() {
          _order = order;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_order != null ? 'Track ${_order!.orderCode}' : 'Laundry Tracking'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || _order == null
              ? Center(child: Text(_error ?? 'Order not found'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _order!.orderCode,
                                  style: const TextStyle(
                                    color: AppColors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Colors.white24,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    _order!.status,
                                    style: const TextStyle(color: AppColors.white, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Service: ${_order!.service?.name ?? 'Laundry'} • ${_order!.totalClothes} pcs • ${_order!.weightKg} KG',
                              style: const TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Estimated Completion: ${AppFormatters.formatJakartaDateTime(_order!.estimatedCompletionAt)}',
                              style: const TextStyle(color: AppColors.white, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Last Updated: ${AppFormatters.formatJakartaDateTime(_order!.updatedAt)}',
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                            if (_order!.latestPaymentStatus != 'Paid') ...[
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.white,
                                  foregroundColor: AppColors.primaryPurple,
                                ),
                                onPressed: () => context.push('/payment/${_order!.id}', extra: _order),
                                icon: const Icon(Icons.payment_rounded),
                                label: Text('Pay ${AppFormatters.rupiah(_order!.totalPrice)}'),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_order!.adminNotes != null && _order!.adminNotes!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.note_alt_outlined, color: AppColors.primaryPurple),
                            title: const Text('Admin Notes', style: TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text(_order!.adminNotes!),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Laundry Progress Timeline',
                                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 16),
                              if (_order!.status == 'Cancelled')
                                const StatusBadge(label: 'Cancelled')
                              else
                                ..._buildTimeline(),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Status Change History',
                                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 12),
                              ..._order!.statusLogs.map(
                                (log) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.history_rounded, color: AppColors.primaryPurple),
                                  title: Text(log.status, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  subtitle: Text(
                                    '${log.notes ?? ''}\n${AppFormatters.formatJakartaDateTime(log.createdAt)}',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  List<Widget> _buildTimeline() {
    final currentIdx = _timelineSteps.indexOf(_order!.status);
    return List.generate(_timelineSteps.length, (i) {
      final step = _timelineSteps[i];
      final done = currentIdx >= i;
      final isCurrent = currentIdx == i;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? AppColors.primaryPurple : AppColors.borderLight,
                ),
                child: Icon(
                  done ? Icons.check : Icons.circle,
                  size: 14,
                  color: AppColors.white,
                ),
              ),
              if (i < _timelineSteps.length - 1)
                Container(
                  width: 2,
                  height: 26,
                  color: done ? AppColors.primaryPurple : AppColors.borderLight,
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                step,
                style: TextStyle(
                  fontWeight: isCurrent ? FontWeight.w800 : (done ? FontWeight.w600 : FontWeight.w400),
                  color: isCurrent
                      ? AppColors.primaryPurple
                      : (done ? AppColors.darkText : AppColors.mutedText),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}
