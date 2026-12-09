import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/cinax_avatar.dart';
import '../../core/widgets/toast_helper.dart';
import '../../providers/auth_provider.dart';
import '../camera/camera_capture_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<AuthProvider>().refreshProfile();
      _syncControllers();
    });
  }

  void _syncControllers() {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    _nameCtrl.text = user.fullName;
    _usernameCtrl.text = user.username;
    _emailCtrl.text = user.email;
    _phoneCtrl.text = user.phoneNumber;
    _bioCtrl.text = user.bio ?? '';
    _locationCtrl.text = user.location ?? '';
    _addressCtrl.text = user.address ?? '';
  }

  Future<void> _pickAndUploadPhoto({required bool isCover}) async {
    final file = await Navigator.push<XFile>(
      context,
      MaterialPageRoute(
        builder: (_) => CameraCaptureScreen(
          title: isCover ? 'Update Cover Photo' : 'Update Profile Photo',
        ),
      ),
    );
    if (file == null || !mounted) return;
    final auth = context.read<AuthProvider>();
    final ok = isCover ? await auth.uploadCoverPhoto(file) : await auth.uploadProfilePhoto(file);
    if (!mounted) return;
    if (ok) {
      ToastHelper.showSuccess(context, isCover ? 'Cover photo updated!' : 'Profile photo updated!');
    } else {
      ToastHelper.showError(context, auth.error ?? 'Failed to upload photo.');
    }
  }

  Future<void> _saveProfile() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateProfile(
      fullName: _nameCtrl.text.trim(),
      username: _usernameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      phoneNumber: _phoneCtrl.text.trim(),
      bio: _bioCtrl.text.trim(),
      location: _locationCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      setState(() => _editing = false);
      ToastHelper.showSuccess(context, 'Profile saved!');
    } else {
      ToastHelper.showError(context, auth.error ?? 'Failed to save profile.');
    }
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
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                    )
                  : const Text('Update Password'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    _locationCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    if (user == null) return const SizedBox.shrink();

    final baseUrl = auth.apiService.baseUrl;
    final coverUrl = ApiConstants.resolveMediaUrl(baseUrl, user.coverPhoto);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: 170,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: coverUrl.isEmpty ? AppColors.primaryGradient : null,
                      image: coverUrl.isNotEmpty
                          ? DecorationImage(image: CachedNetworkImageProvider(coverUrl), fit: BoxFit.cover)
                          : null,
                    ),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black54,
                                foregroundColor: AppColors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              ),
                              onPressed: () => _pickAndUploadPhoto(isCover: true),
                              icon: const Icon(Icons.photo_camera, size: 16),
                              label: const Text('Change Cover'),
                            ),
                            if (user.coverPhoto != null) ...[
                              const SizedBox(width: 6),
                              IconButton.filled(
                                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                                onPressed: () => auth.deleteCoverPhoto(),
                                icon: const Icon(Icons.delete_outline, color: AppColors.white, size: 18),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 22,
                    bottom: -38,
                    child: Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.white, width: 4),
                            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
                          ),
                          child: CinaxAvatar(
                            photoPath: user.profilePhoto,
                            apiBaseUrl: baseUrl,
                            fallbackName: user.fullName,
                            radius: 44,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: InkWell(
                            onTap: () => _pickAndUploadPhoto(isCover: false),
                            child: const CircleAvatar(
                              radius: 16,
                              backgroundColor: AppColors.primaryPurple,
                              child: Icon(Icons.camera_alt, size: 16, color: AppColors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 48),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                            Text(
                              '@${user.username} • ${user.role.toUpperCase()}',
                              style: const TextStyle(color: AppColors.primaryPurple, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (user.profilePhoto != null)
                              IconButton(
                                tooltip: 'Delete Profile Photo',
                                onPressed: () => auth.deleteProfilePhoto(),
                                icon: const Icon(Icons.no_photography_outlined, color: AppColors.danger),
                              ),
                            OutlinedButton.icon(
                              onPressed: _showChangePasswordDialog,
                              icon: const Icon(Icons.lock_reset_rounded, size: 18),
                              label: const Text('Change Password'),
                            ),
                            ElevatedButton.icon(
                              onPressed: () {
                                if (!_editing) _syncControllers();
                                setState(() => _editing = !_editing);
                              },
                              icon: Icon(_editing ? Icons.close : Icons.edit_outlined, size: 18),
                              label: Text(_editing ? 'Cancel' : 'Edit Profile'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user.bio?.isNotEmpty == true
                          ? user.bio!
                          : 'Professional laundry customer. I love clean clothes and quality service.',
                      style: const TextStyle(fontSize: 14.5, height: 1.45),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.email_outlined, size: 16, color: AppColors.mutedText),
                            const SizedBox(width: 4),
                            Text(user.email, style: const TextStyle(color: AppColors.mutedText)),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.location_on_outlined, size: 16, color: AppColors.mutedText),
                            const SizedBox(width: 4),
                            Text(user.location ?? 'Jakarta, Indonesia', style: const TextStyle(color: AppColors.mutedText)),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_today_outlined, size: 15, color: AppColors.mutedText),
                            const SizedBox(width: 4),
                            Text('Joined ${AppFormatters.formatShortDate(user.createdAt)}',
                                style: const TextStyle(color: AppColors.mutedText)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _CountBadge('Followers', user.followersCount),
                        const SizedBox(width: 14),
                        _CountBadge('Following', user.followingCount),
                        const SizedBox(width: 14),
                        _CountBadge('Posts', user.postsCount),
                        const SizedBox(width: 14),
                        _CountBadge('Orders', user.ordersCount),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_editing) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Edit Profile Information', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
                  const SizedBox(height: 12),
                  TextField(controller: _usernameCtrl, decoration: const InputDecoration(labelText: 'Username')),
                  const SizedBox(height: 12),
                  TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
                  const SizedBox(height: 12),
                  TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Phone Number')),
                  const SizedBox(height: 12),
                  TextField(controller: _bioCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Bio')),
                  const SizedBox(height: 12),
                  TextField(controller: _locationCtrl, decoration: const InputDecoration(labelText: 'Location (City, Country)')),
                  const SizedBox(height: 12),
                  TextField(controller: _addressCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Default Address')),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: auth.isLoading ? null : _saveProfile,
                    child: const Text('Save Changes'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CountBadge extends StatelessWidget {
  final String label;
  final int count;
  const _CountBadge(this.label, this.count);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.softPurple.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text('$count', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: AppColors.primaryPurple)),
            Text(label, style: const TextStyle(color: AppColors.darkText, fontSize: 11.5, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
