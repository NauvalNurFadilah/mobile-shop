import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/toast_helper.dart';
import '../../models/order_model.dart';
import '../../models/payment_model.dart';
import '../../providers/laundry_provider.dart';
import '../camera/camera_capture_screen.dart';

class PaymentScreen extends StatefulWidget {
  final int orderId;
  final OrderModel? initialOrder;

  const PaymentScreen({super.key, required this.orderId, this.initialOrder});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  OrderModel? _order;
  String _selectedCode = 'QRIS';
  PaymentModel? _payment;
  PaymentQRModel? _staticQr;
  PaymentMethodModel? _selectedMethod;
  bool _gatewayConfigured = true;
  bool _loading = false;

  final _senderCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  XFile? _proofFile;
  Uint8List? _proofBytes;

  @override
  void initState() {
    super.initState();
    _order = widget.initialOrder;
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    final laundry = context.read<LaundryProvider>();
    if (laundry.paymentMethods.isEmpty) {
      await laundry.loadInitialCatalog();
    }
    _order ??= await laundry.orderService.getOrderDetail(widget.orderId);
    if (laundry.paymentMethods.isNotEmpty) {
      _selectedCode = laundry.paymentMethods.first.code;
      await _initiatePayment(_selectedCode);
    }
    if (mounted) setState(() {});
  }

  Future<void> _initiatePayment(String code) async {
    setState(() {
      _selectedCode = code;
      _loading = true;
    });
    try {
      final laundry = context.read<LaundryProvider>();
      final res = await laundry.paymentService.createPayment(
        orderId: widget.orderId,
        methodCode: code,
        useGateway: code == 'GATEWAY_QRIS',
      );
      if (!mounted) return;
      setState(() {
        _payment = PaymentModel.fromJson(res['payment'] as Map<String, dynamic>);
        _selectedMethod = res['paymentMethod'] != null
            ? PaymentMethodModel.fromJson(res['paymentMethod'] as Map<String, dynamic>)
            : null;
        _staticQr = res['staticQr'] != null
            ? PaymentQRModel.fromJson(res['staticQr'] as Map<String, dynamic>)
            : null;
        _gatewayConfigured = res['gatewayConfigured'] != false;
      });
    } catch (e) {
      if (mounted) ToastHelper.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _captureProof() async {
    final file = await Navigator.push<XFile>(
      context,
      MaterialPageRoute(builder: (_) => const CameraCaptureScreen(title: 'Payment Proof')),
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _proofFile = file;
      _proofBytes = bytes;
    });
  }

  Future<void> _uploadProof() async {
    if (_payment == null || _proofFile == null) {
      ToastHelper.showError(context, 'Please attach a payment receipt photo first.');
      return;
    }
    setState(() => _loading = true);
    try {
      await context.read<LaundryProvider>().paymentService.uploadPaymentProof(
            paymentId: _payment!.id,
            proofImage: _proofFile!,
            senderName: _senderCtrl.text.trim(),
            notes: _notesCtrl.text.trim(),
          );
      if (!mounted) return;
      await context.read<LaundryProvider>().loadUserDashboard();
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.softPurple,
                child: Icon(Icons.check_circle_rounded, color: AppColors.success, size: 42),
              ),
              const SizedBox(height: 16),
              const Text(
                'Payment Proof Submitted!',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your payment proof is saved. Our admin will verify it shortly, and you will receive a real-time notification.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.mutedText),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pop(context);
                  },
                  child: const Text('Back to Home'),
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) ToastHelper.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _senderCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final laundry = context.watch<LaundryProvider>();
    final baseUrl = laundry.apiService.baseUrl;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text('Pay ${_order?.orderCode ?? 'Order'}')),
      body: ListView(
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
                const Text('Total Payment Due', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 6),
                Text(
                  AppFormatters.rupiah(_order?.totalPrice ?? _payment?.amount ?? 0),
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (_payment != null) ...[
                      Text(
                        'Ref: ${_payment!.transactionRef}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(width: 10),
                      StatusBadge(label: _payment!.status, color: AppColors.white),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text('Choose Payment Method', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: laundry.paymentMethods.map((m) {
              final selected = m.code == _selectedCode;
              return ChoiceChip(
                label: Text(m.name),
                selected: selected,
                onSelected: (_) => _initiatePayment(m.code),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          if (_loading)
            const Center(
              child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
            )
          else if (_payment != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      _selectedMethod?.name ?? _selectedCode,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    if (_selectedMethod?.accountName != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${_selectedMethod!.accountName} • ${_selectedMethod!.accountNumber ?? ''}',
                        style: const TextStyle(color: AppColors.primaryPurple, fontWeight: FontWeight.w600),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (_payment!.dynamicQrString != null && _payment!.dynamicQrString!.isNotEmpty) ...[
                      if (_payment!.dynamicQrString!.startsWith('http'))
                        CachedNetworkImage(
                          imageUrl: _payment!.dynamicQrString!,
                          height: 220,
                          width: 220,
                        )
                      else
                        QrImageView(data: _payment!.dynamicQrString!, size: 220),
                      const SizedBox(height: 8),
                      const Text(
                        'Dynamic Payment Gateway QRIS (Auto-Verified via Webhook)',
                        style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ] else if (_staticQr != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: CachedNetworkImage(
                          imageUrl: ApiConstants.resolveMediaUrl(baseUrl, _staticQr!.qrImagePath),
                          height: 230,
                          width: 230,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Static Merchant QR: ${_staticQr!.accountName} (Requires proof verification)',
                        style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                      ),
                    ] else if (!_gatewayConfigured) ...[
                      const Icon(Icons.settings_suggest_rounded, size: 48, color: AppColors.warning),
                      const SizedBox(height: 8),
                      const Text(
                        'Dynamic gateway requires MIDTRANS_SERVER_KEY or XENDIT_SECRET_KEY in backend .env. Use manual QRIS/e-wallet or configure keys.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.mutedText),
                      ),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.softPurple.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _selectedMethod?.instructions ?? 'Follow the account details above to complete transfer.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                    if (_selectedMethod?.instructions != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _selectedMethod!.instructions!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.mutedText, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_payment!.provider == 'manual')
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Upload Payment Proof',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _senderCtrl,
                        decoration: const InputDecoration(labelText: 'Sender Account Name'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _notesCtrl,
                        decoration: const InputDecoration(labelText: 'Transfer Reference / Notes (optional)'),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: _captureProof,
                            icon: const Icon(Icons.upload_file_rounded),
                            label: Text(_proofFile == null ? 'Select / Capture Receipt' : 'Change Receipt'),
                          ),
                          if (_proofBytes != null) ...[
                            const SizedBox(width: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(_proofBytes!, width: 56, height: 56, fit: BoxFit.cover),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loading ? null : _uploadProof,
                        child: const Text('Submit Payment Proof'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
