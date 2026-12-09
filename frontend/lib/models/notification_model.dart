class NotificationModel {
  final int id;
  final String type;
  final String title;
  final String message;
  final String? referenceType;
  final int? referenceId;
  final bool isRead;
  final DateTime? createdAt;

  NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    this.referenceType,
    this.referenceId,
    this.isRead = false,
    this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: (json['id'] as num).toInt(),
      type: json['type']?.toString() ?? 'info',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      referenceType: json['reference_type']?.toString(),
      referenceId: (json['reference_id'] as num?)?.toInt(),
      isRead: json['is_read'] == true,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
    );
  }
}

class AddressModel {
  final int id;
  final String label;
  final String recipientName;
  final String phoneNumber;
  final String fullAddress;
  final String? city;
  final double? latitude;
  final double? longitude;
  final bool isDefault;

  AddressModel({
    required this.id,
    required this.label,
    required this.recipientName,
    required this.phoneNumber,
    required this.fullAddress,
    this.city,
    this.latitude,
    this.longitude,
    this.isDefault = false,
  });

  factory AddressModel.fromJson(Map<String, dynamic> json) {
    return AddressModel(
      id: (json['id'] as num).toInt(),
      label: json['label']?.toString() ?? 'Home',
      recipientName: json['recipient_name']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString() ?? '',
      fullAddress: json['full_address']?.toString() ?? '',
      city: json['city']?.toString(),
      latitude: double.tryParse(json['latitude']?.toString() ?? ''),
      longitude: double.tryParse(json['longitude']?.toString() ?? ''),
      isDefault: json['is_default'] == true,
    );
  }
}

class BusinessLocationModel {
  final int id;
  final String businessName;
  final String address;
  final String? phoneNumber;
  final double latitude;
  final double longitude;
  final double pickupRadiusKm;
  final double deliveryRadiusKm;
  final double baseDeliveryFee;
  final String businessHours;
  final String? pickupArea;
  final String? deliveryArea;

  BusinessLocationModel({
    required this.id,
    required this.businessName,
    required this.address,
    this.phoneNumber,
    required this.latitude,
    required this.longitude,
    required this.pickupRadiusKm,
    required this.deliveryRadiusKm,
    required this.baseDeliveryFee,
    required this.businessHours,
    this.pickupArea,
    this.deliveryArea,
  });

  factory BusinessLocationModel.fromJson(Map<String, dynamic> json) {
    return BusinessLocationModel(
      id: (json['id'] as num?)?.toInt() ?? 1,
      businessName: json['business_name']?.toString() ?? 'DEMO CINAX Laundry HQ',
      address: json['address']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString(),
      latitude: double.tryParse(json['latitude']?.toString() ?? '-6.2246') ?? -6.2246,
      longitude: double.tryParse(json['longitude']?.toString() ?? '106.8097') ?? 106.8097,
      pickupRadiusKm: double.tryParse(json['pickup_radius_km']?.toString() ?? '15') ?? 15,
      deliveryRadiusKm: double.tryParse(json['delivery_radius_km']?.toString() ?? '15') ?? 15,
      baseDeliveryFee: double.tryParse(json['base_delivery_fee']?.toString() ?? '5000') ?? 5000,
      businessHours: json['business_hours']?.toString() ?? 'Mon - Sun: 07:00 - 21:00 WIB',
      pickupArea: json['pickup_area']?.toString(),
      deliveryArea: json['delivery_area']?.toString(),
    );
  }
}
