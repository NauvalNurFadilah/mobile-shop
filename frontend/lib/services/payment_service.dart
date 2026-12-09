import 'package:image_picker/image_picker.dart';
import '../models/payment_model.dart';
import 'api_service.dart';

class PaymentService {
  final ApiService _api;
  PaymentService(this._api);

  Future<List<PaymentMethodModel>> getPaymentMethods() async {
    final res = await _api.get('/payments/methods');
    return (res['data'] as List)
        .map((e) => PaymentMethodModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<PaymentQRModel>> getPaymentQRs({String? provider}) async {
    final res = await _api.get('/payments/qr', query: {
      if (provider != null) 'provider': provider,
    });
    return (res['data'] as List)
        .map((e) => PaymentQRModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> createPayment({
    required int orderId,
    required String methodCode,
    bool useGateway = false,
  }) async {
    final res = await _api.post('/payments/create', data: {
      'order_id': orderId,
      'method_code': methodCode,
      'use_gateway': useGateway,
    });
    return res['data'] as Map<String, dynamic>;
  }

  Future<void> uploadPaymentProof({
    required int paymentId,
    required XFile proofImage,
    String? senderName,
    String? notes,
  }) async {
    await _api.uploadMultipart(
      '/payments/upload-proof',
      fields: {
        'payment_id': paymentId.toString(),
        if (senderName != null) 'sender_name': senderName,
        if (notes != null) 'notes': notes,
      },
      fileField: 'proof',
      files: [proofImage],
    );
  }

  Future<List<PaymentModel>> getPaymentHistory() async {
    final res = await _api.get('/payments/history');
    return (res['data'] as List)
        .map((e) => PaymentModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
