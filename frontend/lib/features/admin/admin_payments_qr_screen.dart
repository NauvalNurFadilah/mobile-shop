import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/toast_helper.dart';
import '../../providers/admin_provider.dart';
import '../camera/camera_capture_screen.dart';

class AdminPaymentsQrScreen extends StatefulWidget {
  const AdminPaymentsQrScreen({super.key});

  @override
  State<AdminPaymentsQrScreen> createState() => _AdminPaymentsQrScreenState();
}

class _AdminPaymentsQrScreenState extends State<AdminPaymentsQrScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final admin = context.read<AdminProvider>();
      admin.loadPayments();
      admin.loadQRCodes();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _showUploadQrDialog() async {
    String provider = 'QRIS';
    final accountCtrl = TextEditingController(text: 'DEMO CINAX OFFICIAL');
    final instructionsCtrl = TextEditingController();
    XFile? selectedFile;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Upload Payment QR Code'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: provider,
                  decoration: const InputDecoration(labelText: 'Payment Provider'),
                  items: ['QRIS', 'OVO', 'DANA', 'GOPAY', 'SHOPEEPAY', 'BANK_TRANSFER', 'TOKOPEDIA']
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => provider = v ?? 'QRIS'),
                ),
                const SizedBox(height: 10),
                TextField(controller: accountCtrl, decoration: const InputDecoration(labelText: 'Account Name')),
                const SizedBox(height: 10),
                TextField(
                  controller: instructionsCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Payment Instructions'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final f = await Navigator.push<XFile>(
                      context,
                      MaterialPageRoute(builder: (_) => const CameraCaptureScreen(title: 'Select QR Image')),
                    );
                    if (f != null) setDialogState(() => selectedFile = f);
                  },
                  icon: const Icon(Icons.qr_code_2),
                  label: Text(selectedFile == null ? 'Select QR Image (PNG/JPG/WebP)' : selectedFile!.name),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (selectedFile == null) {
                  ToastHelper.showError(context, 'Please choose a QR image file.');
                  return;
                }
                final ok = await context.read<AdminProvider>().uploadQR(
                      provider: provider,
                      accountName: accountCtrl.text.trim(),
                      instructions: instructionsCtrl.text.trim(),
                      qrImage: selectedFile!,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  if (ok) {
                    ToastHelper.showSuccess(context, 'QR code saved!');
                  } else {
                    ToastHelper.showError(context, context.read<AdminProvider>().error ?? 'Upload failed');
                  }
                }
              },
              child: const Text('Upload QR'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final baseUrl = admin.apiService.baseUrl;

    return Column(
      children: [
        Container(
          color: AppColors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: AppColors.primaryPurple,
            indicatorColor: AppColors.primaryPurple,
            tabs: const [
              Tab(text: 'Payments Verification'),
              Tab(text: 'QR Code Management'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Payments
              RefreshIndicator(
                onRefresh: () => admin.loadPayments(),
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: admin.payments.length,
                  itemBuilder: (_, i) {
                    final p = admin.payments[i];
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
                                Text('${p.orderCode ?? 'Order #${p.orderId}'} • ${p.methodCode}',
                                    style: const TextStyle(fontWeight: FontWeight.w800)),
                                StatusBadge(label: p.status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('${p.customerName ?? ''} • ${p.transactionRef}'),
                            Text(AppFormatters.rupiah(p.amount),
                                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primaryPurple)),
                            if (p.proofs.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              const Text('Uploaded Proof:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: CachedNetworkImage(
                                  imageUrl: ApiConstants.resolveMediaUrl(baseUrl, p.proofs.last.imagePath),
                                  height: 140,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              children: [
                                if (p.status != 'Paid' && p.status != 'Refunded')
                                  ElevatedButton(
                                    onPressed: () async {
                                      await admin.adminService.verifyPayment(p.id, approved: true);
                                      await admin.loadPayments();
                                    },
                                    child: const Text('Verify Paid'),
                                  ),
                                if (p.status == 'Pending')
                                  OutlinedButton(
                                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                                    onPressed: () async {
                                      await admin.adminService.verifyPayment(p.id,
                                          approved: false, notes: 'Invalid payment proof');
                                      await admin.loadPayments();
                                    },
                                    child: const Text('Reject'),
                                  ),
                                if (p.status == 'Paid')
                                  OutlinedButton(
                                    onPressed: () async {
                                      await admin.adminService.refundPayment(p.id, reason: 'Admin issued refund');
                                      await admin.loadPayments();
                                    },
                                    child: const Text('Refund'),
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
              // Tab 2: QR Code Management
              Scaffold(
                backgroundColor: AppColors.background,
                floatingActionButton: FloatingActionButton.extended(
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: AppColors.white,
                  onPressed: _showUploadQrDialog,
                  icon: const Icon(Icons.qr_code_2),
                  label: const Text('Upload QR'),
                ),
                body: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: admin.qrCodes.length,
                  itemBuilder: (_, i) {
                    final qr = admin.qrCodes[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: CachedNetworkImage(
                            imageUrl: ApiConstants.resolveMediaUrl(baseUrl, qr.qrImagePath),
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                          ),
                        ),
                        title: Text('${qr.provider} • ${qr.accountName}',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(qr.instructions ?? 'Static QR code'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: qr.isActive,
                              onChanged: (v) async {
                                await admin.adminService.togglePaymentQR(qr.id, v);
                                await admin.loadQRCodes();
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                              onPressed: () async {
                                await admin.adminService.deletePaymentQR(qr.id);
                                await admin.loadQRCodes();
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
