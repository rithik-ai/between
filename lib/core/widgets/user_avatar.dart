import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Reusable circular user avatar with safe URL resolution, loading state,
/// error fallback to user initial, and optional tap navigation.
class UserAvatar extends StatelessWidget {
  final String? avatarUrl;
  final String displayName;
  final double radius;
  final VoidCallback? onTap;
  final bool showBorder;
  final Color? backgroundColor;

  const UserAvatar({
    super.key,
    required this.avatarUrl,
    required this.displayName,
    this.radius = 20,
    this.onTap,
    this.showBorder = false,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = AppConfig.buildMediaUrl(avatarUrl);
    final initial = displayName.trim().isNotEmpty ? displayName.trim()[0].toUpperCase() : '?';
    final size = radius * 2;
    final bgColor = backgroundColor ?? AppColors.surfaceRaised;

    Widget fallback = Container(
      width: size,
      height: size,
      color: bgColor,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: AppTypography.titleSmall.copyWith(
          color: AppColors.accent,
          fontSize: radius * 0.72,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    Widget avatarContent = ClipOval(
      child: resolvedUrl.isNotEmpty
          ? Image.network(
              resolvedUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  width: size,
                  height: size,
                  color: bgColor,
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: radius * 0.65,
                    height: radius * 0.65,
                    child: const CircularProgressIndicator(
                      strokeWidth: 1.8,
                      color: AppColors.accent,
                    ),
                  ),
                );
              },
              errorBuilder: (_, __, ___) => fallback,
            )
          : fallback,
    );

    if (showBorder) {
      avatarContent = Container(
        width: size + 6,
        height: size + 6,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.borderStrong, width: 1.8),
        ),
        child: avatarContent,
      );
    }

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: avatarContent,
      );
    }

    return avatarContent;
  }
}
