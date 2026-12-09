import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/cinax_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/toast_helper.dart';
import '../../models/user_model.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadUsers();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showCreateAdminDialog() async {
    final nameCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Admin Account'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
              const SizedBox(height: 10),
              TextField(controller: userCtrl, decoration: const InputDecoration(labelText: 'Username')),
              const SizedBox(height: 10),
              TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
              const SizedBox(height: 10),
              TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password (min 8 chars)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final admin = context.read<AdminProvider>();
              try {
                await admin.adminService.createAdminAccount(
                  fullName: nameCtrl.text.trim(),
                  username: userCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                  password: passCtrl.text,
                );
                await admin.loadUsers();
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) ToastHelper.showSuccess(context, 'Admin account created!');
              } catch (e) {
                if (mounted) ToastHelper.showError(context, e.toString());
              }
            },
            child: const Text('Create Admin'),
          ),
        ],
      ),
    );
  }

  Future<void> _showUserDetailDialog(UserModel u) async {
    final detail = await context.read<AdminProvider>().adminService.getUserDetail(u.id);
    if (!mounted) return;
    final orders = (detail['orders'] as List?) ?? [];
    final payments = (detail['payments'] as List?) ?? [];

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${u.fullName} (@${u.username})'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('ID: ${u.id} • Role: ${u.role}'),
                Text('Email: ${u.email}'),
                Text('Phone: ${u.phoneNumber}'),
                Text('Address: ${u.address ?? '-'}'),
                Text('Registered: ${AppFormatters.formatShortDate(u.createdAt)}'),
                const Divider(height: 20),
                Text('Orders (${orders.length})', style: const TextStyle(fontWeight: FontWeight.w800)),
                ...orders.take(5).map((o) => Text('• ${o['order_code']} — ${o['status']}')),
                const SizedBox(height: 10),
                Text('Payments (${payments.length})', style: const TextStyle(fontWeight: FontWeight.w800)),
                ...payments.take(5).map((p) => Text('• ${p['transaction_ref']} — ${p['status']}')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final auth = context.watch<AuthProvider>();
    final baseUrl = auth.apiService.baseUrl;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onSubmitted: (v) => admin.loadUsers(search: v.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Search users by name, username, or email...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              if (auth.isSuperAdmin) ...[
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: _showCreateAdminDialog,
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  label: const Text('New Admin'),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: admin.isLoading && admin.users.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: admin.users.length,
                  itemBuilder: (_, i) {
                    final u = admin.users[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        onTap: () => _showUserDetailDialog(u),
                        leading: CinaxAvatar(
                          photoPath: u.profilePhoto,
                          apiBaseUrl: baseUrl,
                          fallbackName: u.fullName,
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text('${u.fullName} (@${u.username})',
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                            ),
                            StatusBadge(label: u.isActive ? 'Active' : 'Inactive'),
                          ],
                        ),
                        subtitle: Text(
                          'ID #${u.id} • ${u.email} • ${u.phoneNumber}\nOrders: ${u.ordersCount} • Role: ${u.role}',
                        ),
                        isThreeLine: true,
                        trailing: Switch(
                          value: u.isActive,
                          activeColor: AppColors.primaryPurple,
                          onChanged: (val) async {
                            await admin.adminService.updateUser(u.id, {'is_active': val});
                            await admin.loadUsers(search: _searchCtrl.text.trim());
                          },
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
