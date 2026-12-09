import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/status_badge.dart';
import '../../providers/laundry_provider.dart';

class UserOrdersScreen extends StatefulWidget {
  const UserOrdersScreen({super.key});

  @override
  State<UserOrdersScreen> createState() => _UserOrdersScreenState();
}

class _UserOrdersScreenState extends State<UserOrdersScreen> {
  String _selectedStatus = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LaundryProvider>().loadOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LaundryProvider>();
    final filtered = _selectedStatus == 'All'
        ? provider.orders
        : provider.orders.where((o) => o.status == _selectedStatus).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: ['All', 'Pending', 'Confirmed', 'Washing', 'Ironing', 'Out for Delivery', 'Completed']
                .map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s),
                      selected: _selectedStatus == s,
                      onSelected: (_) => setState(() => _selectedStatus = s),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        Expanded(
          child: provider.isLoading && provider.orders.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? const Center(child: Text('No laundry orders found.'))
                  : RefreshIndicator(
                      onRefresh: () => provider.loadOrders(),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final order = filtered[i];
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
                                      Text(
                                        order.orderCode,
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                                      ),
                                      StatusBadge(label: order.status),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${order.service?.name ?? 'Service'} • ${order.totalClothes} pcs • ${order.weightKg} KG',
                                    style: const TextStyle(color: AppColors.mutedText),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Est. Completion: ${AppFormatters.formatJakartaDateTime(order.estimatedCompletionAt)}',
                                    style: const TextStyle(fontSize: 12.5, color: AppColors.mutedText),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            AppFormatters.rupiah(order.totalPrice),
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primaryPurple,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          StatusBadge(label: order.latestPaymentStatus),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          TextButton(
                                            onPressed: () => context.push('/tracking/${order.id}'),
                                            child: const Text('Track'),
                                          ),
                                          if (order.latestPaymentStatus != 'Paid')
                                            ElevatedButton(
                                              onPressed: () =>
                                                  context.push('/payment/${order.id}', extra: order),
                                              child: const Text('Pay'),
                                            ),
                                        ],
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
        ),
      ],
    );
  }
}
