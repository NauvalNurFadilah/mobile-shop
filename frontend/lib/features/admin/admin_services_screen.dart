import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/toast_helper.dart';
import '../../models/service_model.dart';
import '../../providers/admin_provider.dart';

class AdminServicesScreen extends StatefulWidget {
  const AdminServicesScreen({super.key});

  @override
  State<AdminServicesScreen> createState() => _AdminServicesScreenState();
}

class _AdminServicesScreenState extends State<AdminServicesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadServices();
    });
  }

  Future<void> _showServiceDialog([LaundryServiceModel? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(text: existing != null ? '${existing.pricePerKg.toInt()}' : '10000');
    final minWeightCtrl = TextEditingController(text: existing != null ? '${existing.minWeightKg}' : '2');
    final durationCtrl = TextEditingController(text: existing != null ? '${existing.durationHours}' : '24');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Laundry Service' : 'Edit ${existing.name}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Service Name')),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Description')),
              const SizedBox(height: 10),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Price Per KG (Rp)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: minWeightCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Minimum Weight (KG)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: durationCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Processing Duration (Hours)'),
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
                if (existing == null) {
                  await admin.adminService.createService(
                    name: nameCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    pricePerKg: double.tryParse(priceCtrl.text) ?? 10000,
                    minWeightKg: double.tryParse(minWeightCtrl.text) ?? 1,
                    durationHours: int.tryParse(durationCtrl.text) ?? 24,
                  );
                } else {
                  await admin.adminService.updateService(existing.id, {
                    'name': nameCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'price_per_kg': double.tryParse(priceCtrl.text) ?? existing.pricePerKg,
                    'min_weight_kg': double.tryParse(minWeightCtrl.text) ?? existing.minWeightKg,
                    'duration_hours': int.tryParse(durationCtrl.text) ?? existing.durationHours,
                  });
                }
                await admin.loadServices();
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) ToastHelper.showSuccess(context, 'Service saved to MySQL!');
              } catch (e) {
                if (mounted) ToastHelper.showError(context, e.toString());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryPurple,
        foregroundColor: AppColors.white,
        onPressed: () => _showServiceDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Service'),
      ),
      body: admin.isLoading && admin.services.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: admin.services.length,
              itemBuilder: (_, i) {
                final s = admin.services[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Row(
                      children: [
                        Expanded(child: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800))),
                        StatusBadge(label: s.isActive ? 'Active' : 'Inactive'),
                      ],
                    ),
                    subtitle: Text(
                      '${AppFormatters.rupiah(s.pricePerKg)}/KG • Min ${s.minWeightKg} KG • ${s.durationHours}h\n${s.description}',
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      onSelected: (val) async {
                        if (val == 'edit') {
                          _showServiceDialog(s);
                        } else if (val == 'toggle') {
                          await admin.adminService.updateService(s.id, {'is_active': !s.isActive});
                          await admin.loadServices();
                        } else if (val == 'delete') {
                          await admin.adminService.deleteService(s.id);
                          await admin.loadServices();
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit Service & Price')),
                        PopupMenuItem(value: 'toggle', child: Text(s.isActive ? 'Disable Service' : 'Enable Service')),
                        const PopupMenuItem(value: 'delete', child: Text('Delete Service')),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
