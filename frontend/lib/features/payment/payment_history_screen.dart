import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/status_badge.dart';
import '../../providers/laundry_provider.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LaundryProvider>().loadUserDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final laundry = context.watch<LaundryProvider>();
    final payments = laundry.paymentHistory;

    return RefreshIndicator(
      onRefresh: () => laundry.loadUserDashboard(),
      child: payments.isEmpty
          ? const Center(child: Text('No payment transactions yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: payments.length,
              itemBuilder: (_, i) {
                final p = payments[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.softPurple,
                      child: const Icon(Icons.receipt_rounded, color: AppColors.primaryPurple),
                    ),
                    title: Text(
                      '${p.orderCode ?? 'Order #${p.orderId}'} • ${p.methodCode}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${p.transactionRef}\n${AppFormatters.formatJakartaDateTime(p.paidAt ?? p.createdAt)}',
                    ),
                    isThreeLine: true,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          AppFormatters.rupiah(p.amount),
                          style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primaryPurple),
                        ),
                        const SizedBox(height: 4),
                        StatusBadge(label: p.status),
                      ],
                    ),
                    onTap: p.status != 'Paid'
                        ? () => context.push('/payment/${p.orderId}')
                        : () => context.push('/tracking/${p.orderId}'),
                  ),
                );
              },
            ),
    );
  }
}
