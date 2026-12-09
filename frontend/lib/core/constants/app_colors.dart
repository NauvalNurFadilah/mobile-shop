import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primaryPurple = Color(0xFF7055E8);
  static const Color secondaryPurple = Color(0xFF8B70FF);
  static const Color background = Color(0xFFF7F7FC);
  static const Color white = Color(0xFFFFFFFF);
  static const Color darkText = Color(0xFF25243A);
  static const Color mutedText = Color(0xFF6B7280);
  static const Color borderLight = Color(0xFFE5E7EB);
  static const Color softPurple = Color(0xFFEDE9FE);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryPurple, secondaryPurple],
  );
}
