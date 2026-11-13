import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceRaised,
        title: Text('Leave Sanctuary?', style: AppTypography.titleLarge),
        content: Text(
          'You will need your password to access your archives again.',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Stay', style: AppTypography.bodySmall),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Sign Out', style: AppTypography.bodySmall.copyWith(color: AppColors.accent)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authStateProvider.notifier).logout();
      if (context.mounted) context.go('/welcome');
    }
  }

  Future<void> _handleDeleteAccount(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceRaised,
        title: Text('Erase All Sanctuary Data?', style: AppTypography.titleLarge),
        content: Text(
          'This will permanently delete your account, all memories, journal entries, and companion bonds. This action cannot be reversed.',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: AppTypography.bodySmall),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Permanently Erase', style: AppTypography.bodySmall.copyWith(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authStateProvider.notifier).deleteAccount();
      if (context.mounted) context.go('/welcome');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text('Sanctuary Settings', style: AppTypography.displaySmall.copyWith(fontSize: 20)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('PRIVACY & ARCHIVE', style: AppTypography.monoLabel),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _SettingRow(
                    icon: LucideIcons.shield,
                    title: 'Private by Default',
                    subtitle: 'Journal entries are never shared unless explicitly requested.',
                  ),
                  const Divider(height: 24),
                  _SettingRow(
                    icon: LucideIcons.database,
                    title: 'Archive Architecture',
                    subtitle: 'SQLite relational persistence with PostgreSQL readiness.',
                  ),
                  const Divider(height: 24),
                  _SettingRow(
                    icon: LucideIcons.server,
                    title: 'Active Endpoint',
                    subtitle: AppConfig.apiBaseUrl,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text('ABOUT', style: AppTypography.monoLabel),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Between Us', style: AppTypography.titleMedium),
                  const SizedBox(height: 2),
                  Text('Version 1.0.0 (Build 1)', style: AppTypography.monoMeta),
                  const SizedBox(height: 8),
                  Text(
                    'A quiet place for loud thoughts. Crafted with deliberate typography, restrained motion, and personal privacy.',
                    style: AppTypography.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            AppButton(
              text: 'Sign Out of Sanctuary',
              variant: AppButtonVariant.outline,
              onPressed: () => _handleLogout(context, ref),
            ),
            const SizedBox(height: 14),
            AppButton(
              text: 'Permanently Erase Account & Archive',
              variant: AppButtonVariant.secondary,
              onPressed: () => _handleDeleteAccount(context, ref),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.accent),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.titleSmall),
              const SizedBox(height: 2),
              Text(subtitle, style: AppTypography.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
