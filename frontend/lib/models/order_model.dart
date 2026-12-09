import 'payment_model.dart';
import 'service_model.dart';
import 'user_model.dart';

class OrderItemModel {
  final int id;
  final int? clothingItemId;
  final String itemName;
  final int quantity;
  final double estimatedWeightKg;
  final double extraPrice;

  OrderItemModel({
    required this.id,
    this.clothingItemId,
    required this.itemName,
    required this.quantity,
    required this.estimatedWeightKg,
    required this.extraPrice,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      clothingItemId: (json['clothing_item_id'] as num?)?.toInt(),
      itemName: json['item_name']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      estimatedWeightKg: double.tryParse(json['estimated_weight_kg']?.toString() ?? '0') ?? 0,
      extraPrice: double.tryParse(json['extra_price']?.toString() ?? '0') ?? 0,
    );
  }
}

class OrderStatusLogModel {
  final int id;
  final String status;
  final String? notes;
  final DateTime? estimatedCompletionAt;
  final DateTime? createdAt;
  final String? changedByName;

  OrderStatusLogModel({
    required this.id,
    required this.status,
    this.notes,
    this.estimatedCompletionAt,
    this.createdAt,
    this.changedByName,
  });

  factory OrderStatusLogModel.fromJson(Map<String, dynamic> json) {
    return OrderStatusLogModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? 'Pending',
      notes: json['notes']?.toString(),
      estimatedCompletionAt: json['estimated_completion_at'] != null
          ? DateTime.tryParse(json['estimated_completion_at'].toString())
          : null,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      changedByName: json['changedByUser'] is Map ? json['changedByUser']['full_name']?.toString() : null,
    );
  }
}

class OrderModel {
  final int id;
  final String orderCode;
  final int userId;
  final int serviceId;
  final String customerName;
  final String phoneNumber;
  final int totalClothes;
  final double weightKg;
  final double pricePerKg;
  final double laundrySubtotal;
  final double additionalServiceFee;
  final double deliveryFee;
  final double totalPrice;
  final String status;
  final String pickupAddress;
  final double? pickupLatitude;
  final double? pickupLongitude;
  final String? pickupDate;
  final String? pickupTime;
  final String deliveryAddress;
  final double? deliveryLatitude;
  final double? deliveryLongitude;
  final String? deliverySchedule;
  final DateTime? estimatedCompletionAt;
  final String? specialInstructions;
  final String? adminNotes;
  final String? clothesPhoto;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final LaundryServiceModel? service;
  final UserModel? user;
  final List<OrderItemModel> items;
  final List<OrderStatusLogModel> statusLogs;
  final List<PaymentModel> payments;

  OrderModel({
    required this.id,
    required this.orderCode,
    required this.userId,
    required this.serviceId,
    required this.customerName,
    required this.phoneNumber,
    required this.totalClothes,
    required this.weightKg,
    required this.pricePerKg,
    required this.laundrySubtotal,
    required this.additionalServiceFee,
    required this.deliveryFee,
    required this.totalPrice,
    required this.status,
    required this.pickupAddress,
    this.pickupLatitude,
    this.pickupLongitude,
    this.pickupDate,
    this.pickupTime,
    required this.deliveryAddress,
    this.deliveryLatitude,
    this.deliveryLongitude,
    this.deliverySchedule,
    this.estimatedCompletionAt,
    this.specialInstructions,
    this.adminNotes,
    this.clothesPhoto,
    this.createdAt,
    this.updatedAt,
    this.service,
    this.user,
    this.items = const [],
    this.statusLogs = const [],
    this.payments = const [],
  });

  String get latestPaymentStatus => payments.isNotEmpty ? payments.first.status : 'Unpaid';

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: (json['id'] as num).toInt(),
      orderCode: json['order_code']?.toString() ?? '',
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      serviceId: (json['service_id'] as num?)?.toInt() ?? 0,
      customerName: json['customer_name']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString() ?? '',
      totalClothes: (json['total_clothes'] as num?)?.toInt() ?? 0,
      weightKg: double.tryParse(json['weight_kg']?.toString() ?? '0') ?? 0,
      pricePerKg: double.tryParse(json['price_per_kg']?.toString() ?? '0') ?? 0,
      laundrySubtotal: double.tryParse(json['laundry_subtotal']?.toString() ?? '0') ?? 0,
      additionalServiceFee: double.tryParse(json['additional_service_fee']?.toString() ?? '0') ?? 0,
      deliveryFee: double.tryParse(json['delivery_fee']?.toString() ?? '0') ?? 0,
      totalPrice: double.tryParse(json['total_price']?.toString() ?? '0') ?? 0,
      status: json['status']?.toString() ?? 'Pending',
      pickupAddress: json['pickup_address']?.toString() ?? '',
      pickupLatitude: double.tryParse(json['pickup_latitude']?.toString() ?? ''),
      pickupLongitude: double.tryParse(json['pickup_longitude']?.toString() ?? ''),
      pickupDate: json['pickup_date']?.toString(),
      pickupTime: json['pickup_time']?.toString(),
      deliveryAddress: json['delivery_address']?.toString() ?? '',
      deliveryLatitude: double.tryParse(json['delivery_latitude']?.toString() ?? ''),
      deliveryLongitude: double.tryParse(json['delivery_longitude']?.toString() ?? ''),
      deliverySchedule: json['delivery_schedule']?.toString(),
      estimatedCompletionAt: json['estimated_completion_at'] != null
          ? DateTime.tryParse(json['estimated_completion_at'].toString())
          : null,
      specialInstructions: json['special_instructions']?.toString(),
      adminNotes: json['admin_notes']?.toString(),
      clothesPhoto: json['clothes_photo']?.toString(),
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at'].toString()) : null,
      service: json['service'] is Map<String, dynamic>
          ? LaundryServiceModel.fromJson(json['service'] as Map<String, dynamic>)
          : null,
      user: json['user'] is Map<String, dynamic>
          ? UserModel.fromJson(json['user'] as Map<String, dynamic>)
          : null,
      items: (json['items'] as List?)
              ?.map((e) => OrderItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      statusLogs: (json['statusLogs'] as List?)
              ?.map((e) => OrderStatusLogModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      payments: (json['payments'] as List?)
              ?.map((e) => PaymentModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
