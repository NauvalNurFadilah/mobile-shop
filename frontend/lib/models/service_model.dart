class LaundryServiceModel {
  final int id;
  final String name;
  final String slug;
  final String description;
  final double pricePerKg;
  final double additionalFee;
  final double minWeightKg;
  final int durationHours;
  final String? imagePath;
  final bool isActive;

  LaundryServiceModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.pricePerKg,
    required this.additionalFee,
    required this.minWeightKg,
    required this.durationHours,
    this.imagePath,
    this.isActive = true,
  });

  factory LaundryServiceModel.fromJson(Map<String, dynamic> json) {
    return LaundryServiceModel(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      pricePerKg: double.tryParse(json['price_per_kg']?.toString() ?? '0') ?? 0,
      additionalFee: double.tryParse(json['additional_fee']?.toString() ?? '0') ?? 0,
      minWeightKg: double.tryParse(json['min_weight_kg']?.toString() ?? '1') ?? 1,
      durationHours: (json['duration_hours'] as num?)?.toInt() ?? 24,
      imagePath: json['image_path']?.toString(),
      isActive: json['is_active'] == null ? true : json['is_active'] == true,
    );
  }
}

class ClothingCategoryModel {
  final int id;
  final String name;
  final String categoryKey;
  final double estimatedWeightKg;
  final double extraPrice;
  final String? iconName;

  ClothingCategoryModel({
    required this.id,
    required this.name,
    required this.categoryKey,
    required this.estimatedWeightKg,
    required this.extraPrice,
    this.iconName,
  });

  factory ClothingCategoryModel.fromJson(Map<String, dynamic> json) {
    return ClothingCategoryModel(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      categoryKey: json['category_key']?.toString() ?? '',
      estimatedWeightKg: double.tryParse(json['estimated_weight_kg']?.toString() ?? '0.25') ?? 0.25,
      extraPrice: double.tryParse(json['extra_price']?.toString() ?? '0') ?? 0,
      iconName: json['icon_name']?.toString(),
    );
  }
}
