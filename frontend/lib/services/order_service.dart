import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import '../models/order_model.dart';
import '../models/service_model.dart';
import 'api_service.dart';

class OrderService {
  final ApiService _api;
  OrderService(this._api);

  Future<List<LaundryServiceModel>> getServices({bool includeInactive = false}) async {
    final res = await _api.get('/services', query: {
      if (includeInactive) 'include_inactive': 'true',
    });
    return (res['data'] as List)
        .map((e) => LaundryServiceModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ClothingCategoryModel>> getClothingItems() async {
    final res = await _api.get('/services/clothing-items');
    return (res['data'] as List)
        .map((e) => ClothingCategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> previewPricing({
    required int serviceId,
    required double weightKg,
    required List<Map<String, dynamic>> items,
    bool includeDelivery = true,
  }) async {
    final res = await _api.post('/orders/preview', data: {
      'service_id': serviceId,
      'weight_kg': weightKg,
      'items': items,
      'include_delivery': includeDelivery,
    });
    return res['data'] as Map<String, dynamic>;
  }

  Future<OrderModel> createOrder({
    required int serviceId,
    required String customerName,
    required String phoneNumber,
    required double weightKg,
    required List<Map<String, dynamic>> items,
    required String pickupAddress,
    double? pickupLat,
    double? pickupLng,
    String? pickupDate,
    String? pickupTime,
    required String deliveryAddress,
    double? deliveryLat,
    double? deliveryLng,
    String? deliverySchedule,
    String? specialInstructions,
    XFile? clothesPhoto,
  }) async {
    final fields = <String, dynamic>{
      'service_id': serviceId.toString(),
      'customer_name': customerName,
      'phone_number': phoneNumber,
      'weight_kg': weightKg.toString(),
      'items': jsonEncode(items),
      'pickup_address': pickupAddress,
      if (pickupLat != null) 'pickup_latitude': pickupLat.toString(),
      if (pickupLng != null) 'pickup_longitude': pickupLng.toString(),
      if (pickupDate != null) 'pickup_date': pickupDate,
      if (pickupTime != null) 'pickup_time': pickupTime,
      'delivery_address': deliveryAddress,
      if (deliveryLat != null) 'delivery_latitude': deliveryLat.toString(),
      if (deliveryLng != null) 'delivery_longitude': deliveryLng.toString(),
      if (deliverySchedule != null) 'delivery_schedule': deliverySchedule,
      if (specialInstructions != null) 'special_instructions': specialInstructions,
    };

    final res = clothesPhoto != null
        ? await _api.uploadMultipart('/orders',
            fields: fields, fileField: 'clothes_photo', files: [clothesPhoto])
        : await _api.post('/orders', data: {
            'service_id': serviceId,
            'customer_name': customerName,
            'phone_number': phoneNumber,
            'weight_kg': weightKg,
            'items': items,
            'pickup_address': pickupAddress,
            'pickup_latitude': pickupLat,
            'pickup_longitude': pickupLng,
            'pickup_date': pickupDate,
            'pickup_time': pickupTime,
            'delivery_address': deliveryAddress,
            'delivery_latitude': deliveryLat,
            'delivery_longitude': deliveryLng,
            'delivery_schedule': deliverySchedule,
            'special_instructions': specialInstructions,
          });

    return OrderModel.fromJson(res['data']['order'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> getUserDashboard() async {
    final res = await _api.get('/user/dashboard');
    return res['data'] as Map<String, dynamic>;
  }

  Future<List<OrderModel>> getOrders({String? status}) async {
    final res = await _api.get('/orders', query: {if (status != null) 'status': status});
    return (res['data'] as List).map((e) => OrderModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<OrderModel> getOrderDetail(int orderId) async {
    final res = await _api.get('/orders/$orderId');
    return OrderModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<List<OrderStatusLogModel>> getOrderHistory(int orderId) async {
    final res = await _api.get('/orders/$orderId/history');
    return (res['data']['history'] as List)
        .map((e) => OrderStatusLogModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
