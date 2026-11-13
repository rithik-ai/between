import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(flex: 2),
              // Archival brand motif
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderStrong, width: 1),
                ),
                child: const Center(
                  child: Icon(
                    LucideIcons.compass,
                    size: 24,
                    color: AppColors.accent,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Between Us',
                style: AppTypography.displayLarge.copyWith(fontSize: 40),
              ),
              const SizedBox(height: 12),
              Text(
                'A quiet place for loud thoughts.',
                style: AppTypography.displaySmall.copyWith(
                  color: AppColors.accent,
                  fontSize: 20,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'A private digital sanctuary to preserve your personal journals, meaningful memories, and stories — shared only with those you hold closest.',
                style: AppTypography.bodyMedium.copyWith(
                  height: 1.6,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(flex: 3),
              // Actions
              AppButton(
                text: 'Begin Your Archive',
                onPressed: () => context.push('/register'),
                variant: AppButtonVariant.primary,
              ),
              const SizedBox(height: 12),
              AppButton(
                text: 'Enter Existing Sanctuary',
                onPressed: () => context.push('/login'),
                variant: AppButtonVariant.outline,
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  'Encrypted • Private by Default • Personal',
                  style: AppTypography.monoMeta,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
