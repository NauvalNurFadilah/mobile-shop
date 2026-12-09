import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/cinax_avatar.dart';
import '../../core/widgets/toast_helper.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/laundry_provider.dart';
import '../camera/camera_capture_screen.dart';

class SettingsScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;
  const SettingsScreen({super.key, this.onNavigateTab});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, dynamic> _settings = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await context.read<AuthProvider>().apiService.get('/settings');
      if (mounted) {
        setState(() {
          _settings = Map<String, dynamic>.from(res['data']['settings'] as Map? ?? {});
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveUserSetting(String key, String value) async {
    setState(() => _settings[key] = value);
    try {
      await context.read<AuthProvider>().apiService.put('/settings', data: {
        'settings': {key: value},
      });
      if (mounted) ToastHelper.showSuccess(context, 'Setting saved.');
    } catch (e) {
      if (mounted) ToastHelper.showError(context, e.toString());
    }
  }

  Future<void> _showSingleFieldProfileDialog({
    required String title,
    required String label,
    required String initialValue,
    required Future<bool> Function(String value) onSave,
    int maxLines = 1,
  }) async {
    final ctrl = TextEditingController(text: initialValue);
    bool saving = false;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          content: TextField(
            controller: ctrl,
            maxLines: maxLines,
            decoration: InputDecoration(labelText: label),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      setDialogState(() => saving = true);
                      final ok = await onSave(ctrl.text.trim());
                      if (ctx.mounted && ok) Navigator.pop(ctx);
                      if (!ok) setDialogState(() => saving = false);
                    },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final curCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool obscureCur = true;
    bool obscureNew = true;
    bool saving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.softPurple,
                child: Icon(Icons.lock_reset_rounded, color: AppColors.primaryPurple),
              ),
              SizedBox(width: 12),
              Text('Change Password', style: TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: curCtrl,
                  obscureText: obscureCur,
                  decoration: InputDecoration(
                    labelText: 'Current Password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(obscureCur ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => obscureCur = !obscureCur),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newCtrl,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    labelText: 'New Password (min 6 chars)',
                    prefixIcon: const Icon(Icons.vpn_key_outlined),
                    suffixIcon: IconButton(
                      icon: Icon(obscureNew ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => obscureNew = !obscureNew),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmCtrl,
                  obscureText: obscureNew,
                  decoration: const InputDecoration(
                    labelText: 'Confirm New Password',
                    prefixIcon: Icon(Icons.check_circle_outline),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (newCtrl.text.length < 6) {
                        ToastHelper.showError(context, 'New password must be at least 6 characters.');
                        return;
                      }
                      if (newCtrl.text != confirmCtrl.text) {
                        ToastHelper.showError(context, 'New passwords do not match.');
                        return;
                      }
                      setDialogState(() => saving = true);
                      try {
                        await context
                            .read<AuthProvider>()
                            .authService
                            .changePassword(curCtrl.text, newCtrl.text);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) ToastHelper.showSuccess(context, 'Password updated successfully!');
                      } catch (e) {
                        setDialogState(() => saving = false);
                        if (mounted) ToastHelper.showError(context, e.toString());
                      }
                    },
              child: const Text('Update Password'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPhotoManagerDialog() async {
    final auth = context.read<AuthProvider>();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Profile Photo', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CinaxAvatar(
              photoPath: auth.user?.profilePhoto,
              apiBaseUrl: auth.apiService.baseUrl,
              fallbackName: auth.user?.fullName ?? 'A',
              radius: 42,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final file = await Navigator.push<XFile>(
                    context,
                    MaterialPageRoute(builder: (_) => const CameraCaptureScreen(title: 'Update Photo')),
                  );
                  if (file != null && mounted) {
                    final ok = await auth.uploadProfilePhoto(file);
                    if (mounted && ok) ToastHelper.showSuccess(context, 'Photo updated!');
                  }
                },
                icon: const Icon(Icons.camera_alt_rounded),
                label: const Text('Take / Choose New Photo'),
              ),
            ),
            if (auth.user?.profilePhoto != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () async {
                    await auth.deleteProfilePhoto();
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) ToastHelper.showSuccess(context, 'Photo deleted.');
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove Current Photo'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showUserPaymentMethodsDialog() async {
    final laundry = context.read<LaundryProvider>();
    if (laundry.paymentMethods.isEmpty) await laundry.loadInitialCatalog();
    String selected = _settings['preferred_payment_method']?.toString() ?? 'QRIS';
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Text('Preferred Payment Method', style: TextStyle(fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: laundry.paymentMethods
                    .map(
                      (m) => RadioListTile<String>(
                        value: m.code,
                        groupValue: selected,
                        activeColor: AppColors.primaryPurple,
                        title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        onChanged: (v) => setDialogState(() => selected = v ?? selected),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await context.read<AuthProvider>().apiService.post('/settings/payment-methods', data: {
                  'preferred_method': selected,
                });
                setState(() => _settings['preferred_payment_method'] = selected);
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) ToastHelper.showSuccess(context, 'Preferred payment set to $selected.');
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAdminPaymentConfigDialog() async {
    final laundry = context.read<LaundryProvider>();
    final admin = context.read<AdminProvider>();
    if (laundry.paymentMethods.isEmpty) await laundry.loadInitialCatalog();
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Payment Configuration', style: TextStyle(fontWeight: FontWeight.w800)),
        content: SizedBox(
          width: 440,
          height: 360,
          child: ListView.builder(
            itemCount: laundry.paymentMethods.length,
            itemBuilder: (_, i) {
              final m = laundry.paymentMethods[i];
              return SwitchListTile(
                activeColor: AppColors.primaryPurple,
                title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${m.accountName ?? '-'} • ${m.accountNumber ?? ''}'),
                value: m.isActive,
                onChanged: (val) async {
                  await admin.adminService.updatePaymentMethodConfig(m.id, {'is_active': val});
                  await laundry.loadInitialCatalog();
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) ToastHelper.showSuccess(context, '${m.code} updated.');
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _showBusinessInfoDialog() async {
    final laundry = context.read<LaundryProvider>();
    final admin = context.read<AdminProvider>();
    if (laundry.businessLocation == null) await laundry.loadInitialCatalog();
    final loc = laundry.businessLocation;
    final nameCtrl = TextEditingController(text: loc?.businessName ?? 'DEMO CINAX Laundry & Care HQ');
    final addrCtrl = TextEditingController(text: loc?.address ?? '');
    final hoursCtrl = TextEditingController(text: loc?.businessHours ?? 'Mon - Sun: 07:00 - 21:00 WIB');
    final feeCtrl = TextEditingController(text: '${loc?.baseDeliveryFee.toInt() ?? 5000}');

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Laundry Business Information', style: TextStyle(fontWeight: FontWeight.w800)),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Business Name')),
                const SizedBox(height: 10),
                TextField(controller: addrCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Business Address')),
                const SizedBox(height: 10),
                TextField(controller: hoursCtrl, decoration: const InputDecoration(labelText: 'Business Hours')),
                const SizedBox(height: 10),
                TextField(
                  controller: feeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Base Delivery Fee (Rp)'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await admin.adminService.updateBusinessLocation({
                'business_name': nameCtrl.text.trim(),
                'address': addrCtrl.text.trim(),
                'business_hours': hoursCtrl.text.trim(),
                'base_delivery_fee': double.tryParse(feeCtrl.text) ?? 5000,
              });
              await laundry.loadInitialCatalog();
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) ToastHelper.showSuccess(context, 'Business information saved!');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showToggleDialog({
    required String title,
    required String keyName,
    required String subtitle,
  }) async {
    bool enabled = _settings[keyName]?.toString() != 'false';
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          content: SwitchListTile(
            activeColor: AppColors.primaryPurple,
            title: Text(subtitle),
            value: enabled,
            onChanged: (v) => setDialogState(() => enabled = v),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await _saveUserSetting(keyName, enabled ? 'true' : 'false');
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSystemAndApiDialog() async {
    final auth = context.read<AuthProvider>();
    final storage = auth.storage;
    final urlCtrl = TextEditingController(text: storage.getApiBaseUrl());
    String provider = _settings['payment_provider']?.toString() ?? 'manual';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Text('System & API Settings', style: TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(labelText: 'Express.js Backend API URL'),
              ),
              if (auth.isAdmin) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: ['manual', 'midtrans', 'xendit'].contains(provider) ? provider : 'manual',
                  decoration: const InputDecoration(labelText: 'Active Payment Provider'),
                  items: const [
                    DropdownMenuItem(value: 'manual', child: Text('Manual QRIS / Proof')),
                    DropdownMenuItem(value: 'midtrans', child: Text('Midtrans Gateway')),
                    DropdownMenuItem(value: 'xendit', child: Text('Xendit Gateway')),
                  ],
                  onChanged: (v) => setDialogState(() => provider = v ?? 'manual'),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await storage.setApiBaseUrl(urlCtrl.text.trim());
                if (auth.isAdmin && mounted) {
                  await context.read<AdminProvider>().adminService.updateSystemSettings({
                    'payment_provider': provider,
                  });
                  setState(() => _settings['payment_provider'] = provider);
                }
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) ToastHelper.showSuccess(context, 'System settings updated.');
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final isAdmin = auth.isAdmin;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Top purple account summary header card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryPurple.withValues(alpha: 0.25),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              CinaxAvatar(
                photoPath: user?.profilePhoto,
                apiBaseUrl: auth.apiService.baseUrl,
                fallbackName: user?.fullName ?? 'U',
                radius: 28,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.fullName ?? 'Account',
                      style: const TextStyle(color: AppColors.white, fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '@${user?.username ?? ''} • ${user?.email ?? ''}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.white,
                  foregroundColor: AppColors.primaryPurple,
                ),
                onPressed: _showChangePasswordDialog,
                icon: const Icon(Icons.lock_reset_rounded, size: 18),
                label: const Text('Change PW'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (!isAdmin) ...[
          _SectionCard(
            title: 'User Settings',
            items: [
              _SettingItem(
                Icons.person_outline,
                '1. My Profile',
                'View full profile & photos',
                AppColors.primaryPurple,
                () => widget.onNavigateTab?.call(6),
              ),
              _SettingItem(
                Icons.manage_accounts_outlined,
                '2. Account Settings',
                '@${user?.username ?? ''}',
                AppColors.info,
                () => widget.onNavigateTab?.call(6),
              ),
              _SettingItem(
                Icons.edit_note_rounded,
                '3. Edit Bio',
                user?.bio?.isNotEmpty == true ? user!.bio! : 'Add bio',
                AppColors.secondaryPurple,
                () => _showSingleFieldProfileDialog(
                  title: 'Edit Bio',
                  label: 'Your Bio',
                  initialValue: user?.bio ?? '',
                  maxLines: 3,
                  onSave: (val) => auth.updateProfile(bio: val),
                ),
              ),
              _SettingItem(
                Icons.badge_outlined,
                '4. Change Name',
                user?.fullName ?? '',
                Colors.teal,
                () => _showSingleFieldProfileDialog(
                  title: 'Change Full Name',
                  label: 'Full Name',
                  initialValue: user?.fullName ?? '',
                  onSave: (val) => auth.updateProfile(fullName: val),
                ),
              ),
              _SettingItem(
                Icons.lock_outline_rounded,
                '5. Change Password',
                'Update login password',
                AppColors.danger,
                _showChangePasswordDialog,
              ),
              _SettingItem(
                Icons.email_outlined,
                '6. Change Email',
                user?.email ?? '',
                AppColors.info,
                () => _showSingleFieldProfileDialog(
                  title: 'Change Email',
                  label: 'Email Address',
                  initialValue: user?.email ?? '',
                  onSave: (val) => auth.updateProfile(email: val),
                ),
              ),
              _SettingItem(
                Icons.payment_rounded,
                '7. Payment Methods',
                _settings['preferred_payment_method']?.toString() ?? 'QRIS',
                AppColors.success,
                _showUserPaymentMethodsDialog,
              ),
              _SettingItem(
                Icons.location_on_outlined,
                '8. Address Settings',
                user?.address?.isNotEmpty == true ? user!.address! : 'Set address',
                AppColors.warning,
                () => _showSingleFieldProfileDialog(
                  title: 'Address Settings',
                  label: 'Pickup / Delivery Address',
                  initialValue: user?.address ?? '',
                  maxLines: 2,
                  onSave: (val) => auth.updateProfile(address: val),
                ),
              ),
              _SettingItem(
                Icons.privacy_tip_outlined,
                '9. Privacy Settings',
                _settings['public_profile'] == 'false' ? 'Private' : 'Public',
                AppColors.primaryPurple,
                () => _showToggleDialog(
                  title: 'Privacy Settings',
                  keyName: 'public_profile',
                  subtitle: 'Allow CINAX Community members to view my public profile',
                ),
              ),
              _SettingItem(
                Icons.notifications_active_outlined,
                '10. Notification Settings',
                _settings['push_notifications'] == 'false' ? 'Muted' : 'Active',
                Colors.pink,
                () => _showToggleDialog(
                  title: 'Notification Settings',
                  keyName: 'push_notifications',
                  subtitle: 'Receive real-time laundry, payment, and community alerts',
                ),
              ),
              _SettingItem(
                Icons.palette_outlined,
                '11. Appearance',
                'CINAX Purple Light',
                AppColors.secondaryPurple,
                () => ToastHelper.showInfo(context, 'DEMO CINAX Signature Purple theme is active.'),
              ),
              _SettingItem(
                Icons.language_rounded,
                '12. Language',
                'English (US)',
                Colors.teal,
                () => _saveUserSetting('language', 'en'),
              ),
              _SettingItem(
                Icons.security_rounded,
                '13. Security & Server URL',
                auth.storage.getApiBaseUrl(),
                AppColors.darkText,
                _showSystemAndApiDialog,
              ),
            ],
          ),
        ] else ...[
          _SectionCard(
            title: 'Admin Settings',
            items: [
              _SettingItem(
                Icons.admin_panel_settings_outlined,
                '1. Admin Profile',
                'View admin profile',
                AppColors.primaryPurple,
                () => widget.onNavigateTab?.call(8),
              ),
              _SettingItem(
                Icons.badge_outlined,
                '2. Edit Admin Name',
                user?.fullName ?? 'admin',
                AppColors.info,
                () => _showSingleFieldProfileDialog(
                  title: 'Edit Admin Name',
                  label: 'Admin Full Name',
                  initialValue: user?.fullName ?? '',
                  onSave: (val) => auth.updateProfile(fullName: val),
                ),
              ),
              _SettingItem(
                Icons.edit_note_rounded,
                '3. Edit Admin Bio',
                user?.bio?.isNotEmpty == true ? user!.bio! : 'Set admin bio',
                AppColors.secondaryPurple,
                () => _showSingleFieldProfileDialog(
                  title: 'Edit Admin Bio',
                  label: 'Admin Bio',
                  initialValue: user?.bio ?? '',
                  maxLines: 3,
                  onSave: (val) => auth.updateProfile(bio: val),
                ),
              ),
              _SettingItem(
                Icons.camera_alt_outlined,
                '4. Change Admin Photo',
                user?.profilePhoto != null ? 'Uploaded' : 'Set photo',
                Colors.teal,
                _showPhotoManagerDialog,
              ),
              _SettingItem(
                Icons.lock_outline_rounded,
                '5. Change Admin Password',
                'Update password',
                AppColors.danger,
                _showChangePasswordDialog,
              ),
              _SettingItem(
                Icons.email_outlined,
                '6. Change Admin Email',
                user?.email ?? '',
                AppColors.info,
                () => _showSingleFieldProfileDialog(
                  title: 'Change Admin Email',
                  label: 'Admin Email',
                  initialValue: user?.email ?? '',
                  onSave: (val) => auth.updateProfile(email: val),
                ),
              ),
              _SettingItem(
                Icons.payment_outlined,
                '7. Payment Configuration',
                'QRIS, OVO, DANA, GoPay...',
                AppColors.success,
                _showAdminPaymentConfigDialog,
              ),
              _SettingItem(
                Icons.qr_code_2_rounded,
                '8. QR Code Management',
                'Manage QRIS images',
                AppColors.primaryPurple,
                () => widget.onNavigateTab?.call(4),
              ),
              _SettingItem(
                Icons.storefront_outlined,
                '9. Laundry Business Information',
                'Name & delivery fee',
                AppColors.warning,
                _showBusinessInfoDialog,
              ),
              _SettingItem(
                Icons.location_on_outlined,
                '10. Business Location',
                'Address & radius',
                Colors.pink,
                _showBusinessInfoDialog,
              ),
              _SettingItem(
                Icons.access_time_rounded,
                '11. Business Hours',
                '07:00 - 21:00 WIB',
                Colors.teal,
                _showBusinessInfoDialog,
              ),
              _SettingItem(
                Icons.settings_applications_outlined,
                '12. System Settings',
                _settings['payment_provider']?.toString().toUpperCase() ?? 'MANUAL',
                AppColors.darkText,
                _showSystemAndApiDialog,
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.logout_rounded, color: AppColors.danger),
            ),
            title: const Text('Logout', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w800)),
            subtitle: const Text('Sign out from your account on this device'),
            trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.danger),
            onTap: () async {
              await auth.logout();
              if (context.mounted) context.go('/login');
            },
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<_SettingItem> items;
  const _SectionCard({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            ...items.map(
              (item) => ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: item.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(item.icon, color: item.color, size: 20),
                ),
                title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          item.badgeText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: AppColors.mutedText, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.mutedText),
                  ],
                ),
                onTap: item.onTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingItem {
  final IconData icon;
  final String title;
  final String badgeText;
  final Color color;
  final VoidCallback onTap;
  _SettingItem(this.icon, this.title, this.badgeText, this.color, this.onTap);
}
