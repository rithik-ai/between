import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class ArchivalBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final Color? backgroundColor;

  const ArchivalBadge({
    super.key,
    required this.label,
    this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: color?.withOpacity(0.2) ?? AppColors.border,
          width: 0.8,
        ),
      ),
      child: Text(
        label,
        style: AppTypography.monoLabel.copyWith(
          color: color ?? AppColors.accent,
          fontSize: 11,
        ),
      ),
    );
  }
}
