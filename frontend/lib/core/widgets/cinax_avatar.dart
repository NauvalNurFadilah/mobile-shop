import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../constants/api_constants.dart';
import '../constants/app_colors.dart';

class CinaxAvatar extends StatelessWidget {
  final String? photoPath;
  final String apiBaseUrl;
  final String fallbackName;
  final double radius;

  const CinaxAvatar({
    super.key,
    required this.photoPath,
    required this.apiBaseUrl,
    required this.fallbackName,
    this.radius = 22,
  });

  @override
  Widget build(BuildContext context) {
    final url = ApiConstants.resolveMediaUrl(apiBaseUrl, photoPath);
    final initial = fallbackName.isNotEmpty ? fallbackName[0].toUpperCase() : 'C';

    if (url.isEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.softPurple,
        child: Text(
          initial,
          style: TextStyle(
            color: AppColors.primaryPurple,
            fontWeight: FontWeight.w700,
            fontSize: radius * 0.75,
          ),
        ),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.softPurple,
      backgroundImage: CachedNetworkImageProvider(url),
    );
  }
}
