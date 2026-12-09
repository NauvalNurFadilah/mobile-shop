import 'package:image_picker/image_picker.dart';
import '../models/order_model.dart';
import '../models/payment_model.dart';
import '../models/service_model.dart';
import '../models/user_model.dart';
import 'api_service.dart';

class AdminService {
  final ApiService _api;
  AdminService(this._api);

  Future<Map<String, dynamic>> getDashboard() async {
    final res = await _api.get('/admin/dashboard');
    return res['data'] as Map<String, dynamic>;
  }

  Future<List<UserModel>> getUsers({String search = ''}) async {
    final res = await _api.get('/admin/users', query: {
      if (search.isNotEmpty) 'search': search,
      'limit': 100,
    });
    return (res['data'] as List).map((e) => UserModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Map<String, dynamic>> getUserDetail(int userId) async {
    final res = await _api.get('/admin/users/$userId');
    return res['data'] as Map<String, dynamic>;
  }

  Future<void> updateUser(int userId, Map<String, dynamic> data) async {
    await _api.put('/admin/users/$userId', data: data);
  }

  Future<void> createAdminAccount({
    required String fullName,
    required String username,
    required String email,
    required String password,
    String roleName = 'admin',
  }) async {
    await _api.post('/admin/admins', data: {
      'full_name': fullName,
      'username': username,
      'email': email,
      'password': password,
      'role_name': roleName,
    });
  }

  Future<List<OrderModel>> getOrders({String? status, String search = ''}) async {
    final res = await _api.get('/admin/orders', query: {
      if (status != null && status.isNotEmpty) 'status': status,
      if (search.isNotEmpty) 'search': search,
      'limit': 100,
    });
    return (res['data'] as List).map((e) => OrderModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<OrderModel> updateOrderStatus(
    int orderId, {
    required String status,
    String? notes,
    String? estimatedCompletionAt,
  }) async {
    final res = await _api.put('/admin/orders/$orderId/status', data: {
      'status': status,
      if (notes != null) 'notes': notes,
      if (estimatedCompletionAt != null) 'estimated_completion_at': estimatedCompletionAt,
    });
    return OrderModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<OrderModel> updateOrderSchedule(
    int orderId, {
    required String estimatedCompletionAt,
    String? deliverySchedule,
    String? processingNotes,
  }) async {
    final res = await _api.put('/admin/orders/$orderId/schedule', data: {
      'estimated_completion_at': estimatedCompletionAt,
      if (deliverySchedule != null) 'delivery_schedule': deliverySchedule,
      if (processingNotes != null) 'processing_notes': processingNotes,
    });
    return OrderModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<LaundryServiceModel> createService({
    required String name,
    required String description,
    required double pricePerKg,
    double additionalFee = 0,
    double minWeightKg = 1,
    int durationHours = 24,
    XFile? image,
  }) async {
    final fields = {
      'name': name,
      'description': description,
      'price_per_kg': pricePerKg.toString(),
      'additional_fee': additionalFee.toString(),
      'min_weight_kg': minWeightKg.toString(),
      'duration_hours': durationHours.toString(),
    };
    final res = image != null
        ? await _api.uploadMultipart('/admin/services', fields: fields, fileField: 'image', files: [image])
        : await _api.post('/admin/services', data: fields);
    return LaundryServiceModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<LaundryServiceModel> updateService(int id, Map<String, dynamic> data, {XFile? image}) async {
    final res = image != null
        ? await _api.uploadMultipart('/admin/services/$id',
            method: 'PUT',
            fields: data.map((k, v) => MapEntry(k, v.toString())),
            fileField: 'image',
            files: [image])
        : await _api.put('/admin/services/$id', data: data);
    return LaundryServiceModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteService(int id) => _api.delete('/admin/services/$id');

  Future<List<PaymentModel>> getPayments({String? status}) async {
    final res = await _api.get('/admin/payments', query: {
      if (status != null && status.isNotEmpty) 'status': status,
    });
    return (res['data'] as List).map((e) => PaymentModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> verifyPayment(int paymentId, {required bool approved, String? notes}) async {
    await _api.post('/admin/payments/$paymentId/verify', data: {
      'approved': approved,
      if (notes != null) 'notes': notes,
    });
  }

  Future<void> refundPayment(int paymentId, {required String reason}) async {
    await _api.post('/admin/payments/$paymentId/refund', data: {'reason': reason});
  }

  Future<List<PaymentQRModel>> getPaymentQRs() async {
    final res = await _api.get('/admin/payment-qr', query: {'all': 'true'});
    return (res['data'] as List).map((e) => PaymentQRModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<PaymentQRModel> createPaymentQR({
    required String provider,
    required String accountName,
    String? instructions,
    required XFile qrImage,
  }) async {
    final res = await _api.uploadMultipart(
      '/admin/payment-qr',
      fields: {
        'provider': provider,
        'account_name': accountName,
        if (instructions != null) 'instructions': instructions,
      },
      fileField: 'qr_image',
      files: [qrImage],
    );
    return PaymentQRModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> togglePaymentQR(int id, bool isActive) async {
    await _api.put('/admin/payment-qr/$id', data: {'is_active': isActive});
  }

  Future<void> deletePaymentQR(int id) => _api.delete('/admin/payment-qr/$id');

  Future<Map<String, dynamic>> getRevenueReport({String? search, String? methodCode}) async {
    final res = await _api.get('/admin/revenue', query: {
      if (search != null && search.isNotEmpty) 'search': search,
      if (methodCode != null && methodCode.isNotEmpty) 'method_code': methodCode,
    });
    return res['data'] as Map<String, dynamic>;
  }

  Future<String> exportRevenueCsv() => _api.getRawText('/admin/revenue', query: {'export_csv': 'true'});

  Future<List<dynamic>> getReports() async {
    final res = await _api.get('/admin/reports');
    return res['data'] as List;
  }

  Future<void> resolveReport(int id, {required String status, bool hideContent = false}) async {
    await _api.put('/admin/reports/$id/resolve', data: {
      'status': status,
      'hide_content': hideContent,
    });
  }

  Future<void> updateBusinessLocation(Map<String, dynamic> data) async {
    await _api.put('/admin/location', data: data);
  }

  Future<void> updateSystemSettings(Map<String, dynamic> settings) async {
    await _api.put('/admin/settings', data: {'settings': settings});
  }

  Future<void> updatePaymentMethodConfig(int id, Map<String, dynamic> data) async {
    await _api.put('/admin/payment-methods/$id', data: data);
  }
}
