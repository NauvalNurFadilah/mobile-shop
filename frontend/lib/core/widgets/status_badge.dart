import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color? color;

  const StatusBadge({super.key, required this.label, this.color});

  Color _resolveColor() {
    if (color != null) return color!;
    switch (label.toLowerCase()) {
      case 'completed':
      case 'paid':
      case 'resolved':
      case 'active':
        return AppColors.success;
      case 'cancelled':
      case 'failed':
      case 'rejected':
      case 'inactive':
        return AppColors.danger;
      case 'pending':
      case 'unpaid':
      case 'refunded':
        return AppColors.warning;
      default:
        return AppColors.primaryPurple;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _resolveColor();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: c,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
