import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/toast_helper.dart';
import '../../providers/auth_provider.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  bool _stepReset = false;
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _tokenCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestReset() async {
    setState(() => _loading = true);
    try {
      final token = await context.read<AuthProvider>().authService.forgotPassword(_emailCtrl.text.trim());
      if (!mounted) return;
      if (token != null) {
        _tokenCtrl.text = token;
      }
      setState(() => _stepReset = true);
      ToastHelper.showSuccess(context, 'Reset token generated. Enter your new password.');
    } catch (e) {
      if (mounted) ToastHelper.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmReset() async {
    setState(() => _loading = true);
    try {
      await context.read<AuthProvider>().authService.resetPassword(
            _tokenCtrl.text.trim(),
            _newPassCtrl.text,
          );
      if (!mounted) return;
      ToastHelper.showSuccess(context, 'Password reset successfully!');
      context.go('/login');
    } catch (e) {
      if (mounted) ToastHelper.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Reset Password')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _stepReset ? 'Enter New Password' : 'Forgot Password',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    if (!_stepReset) ...[
                      TextField(
                        controller: _emailCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Registered Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _loading ? null : _requestReset,
                        child: const Text('Send Reset Token'),
                      ),
                    ] else ...[
                      TextField(
                        controller: _tokenCtrl,
                        decoration: const InputDecoration(labelText: 'Reset Token'),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _newPassCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'New Password (min 6 chars)'),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _loading ? null : _confirmReset,
                        child: const Text('Confirm New Password'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
