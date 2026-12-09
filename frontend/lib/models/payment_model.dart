class PaymentMethodModel {
  final int id;
  final String code;
  final String name;
  final String category;
  final String providerType;
  final String? accountName;
  final String? accountNumber;
  final String? instructions;
  final bool isActive;

  PaymentMethodModel({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    required this.providerType,
    this.accountName,
    this.accountNumber,
    this.instructions,
    this.isActive = true,
  });

  factory PaymentMethodModel.fromJson(Map<String, dynamic> json) {
    return PaymentMethodModel(
      id: (json['id'] as num).toInt(),
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'ewallet',
      providerType: json['provider_type']?.toString() ?? 'manual',
      accountName: json['account_name']?.toString(),
      accountNumber: json['account_number']?.toString(),
      instructions: json['instructions']?.toString(),
      isActive: json['is_active'] == null ? true : json['is_active'] == true,
    );
  }
}

class PaymentQRModel {
  final int id;
  final int? paymentMethodId;
  final String provider;
  final String accountName;
  final String qrImagePath;
  final String? instructions;
  final bool isActive;

  PaymentQRModel({
    required this.id,
    this.paymentMethodId,
    required this.provider,
    required this.accountName,
    required this.qrImagePath,
    this.instructions,
    this.isActive = true,
  });

  factory PaymentQRModel.fromJson(Map<String, dynamic> json) {
    return PaymentQRModel(
      id: (json['id'] as num).toInt(),
      paymentMethodId: (json['payment_method_id'] as num?)?.toInt(),
      provider: json['provider']?.toString() ?? '',
      accountName: json['account_name']?.toString() ?? '',
      qrImagePath: json['qr_image_path']?.toString() ?? '',
      instructions: json['instructions']?.toString(),
      isActive: json['is_active'] == null ? true : json['is_active'] == true,
    );
  }
}

class PaymentProofModel {
  final int id;
  final String imagePath;
  final String? senderName;
  final String? notes;
  final DateTime? createdAt;

  PaymentProofModel({
    required this.id,
    required this.imagePath,
    this.senderName,
    this.notes,
    this.createdAt,
  });

  factory PaymentProofModel.fromJson(Map<String, dynamic> json) {
    return PaymentProofModel(
      id: (json['id'] as num).toInt(),
      imagePath: json['image_path']?.toString() ?? '',
      senderName: json['sender_name']?.toString(),
      notes: json['notes']?.toString(),
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
    );
  }
}

class PaymentModel {
  final int id;
  final String transactionRef;
  final int orderId;
  final int userId;
  final String methodCode;
  final String provider;
  final double amount;
  final String status;
  final String? dynamicQrString;
  final String? paymentUrl;
  final String? vaNumber;
  final DateTime? expiresAt;
  final DateTime? paidAt;
  final String? verificationNotes;
  final DateTime? createdAt;
  final String? orderCode;
  final String? customerName;
  final List<PaymentProofModel> proofs;

  PaymentModel({
    required this.id,
    required this.transactionRef,
    required this.orderId,
    required this.userId,
    required this.methodCode,
    required this.provider,
    required this.amount,
    required this.status,
    this.dynamicQrString,
    this.paymentUrl,
    this.vaNumber,
    this.expiresAt,
    this.paidAt,
    this.verificationNotes,
    this.createdAt,
    this.orderCode,
    this.customerName,
    this.proofs = const [],
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: (json['id'] as num).toInt(),
      transactionRef: json['transaction_ref']?.toString() ?? '',
      orderId: (json['order_id'] as num?)?.toInt() ?? 0,
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      methodCode: json['method_code']?.toString() ?? 'QRIS',
      provider: json['provider']?.toString() ?? 'manual',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      status: json['status']?.toString() ?? 'Unpaid',
      dynamicQrString: json['dynamic_qr_string']?.toString(),
      paymentUrl: json['payment_url']?.toString(),
      vaNumber: json['va_number']?.toString(),
      expiresAt: json['expires_at'] != null ? DateTime.tryParse(json['expires_at'].toString()) : null,
      paidAt: json['paid_at'] != null ? DateTime.tryParse(json['paid_at'].toString()) : null,
      verificationNotes: json['verification_notes']?.toString(),
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      orderCode: json['order'] is Map ? json['order']['order_code']?.toString() : null,
      customerName: json['user'] is Map ? json['user']['full_name']?.toString() : null,
      proofs: (json['proofs'] as List?)
              ?.map((e) => PaymentProofModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
