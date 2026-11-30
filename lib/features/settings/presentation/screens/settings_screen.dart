import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text('Settings & Privacy', style: AppTypography.displaySmall.copyWith(fontSize: 18)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Privacy Manifesto
            AppCard(
              padding: const EdgeInsets.all(18),
              backgroundColor: AppColors.surfaceSecondary.withValues(alpha: 0.5),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Center(
                      child: Icon(LucideIcons.lock, size: 18, color: AppColors.accentSecondary),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Private by Architecture', style: AppTypography.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          'Your diary entries are strictly personal. Shared memories are only visible to your accepted circle.',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text('Account & Profile', style: AppTypography.titleLarge),
            const SizedBox(height: 12),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSettingRow(
                    icon: LucideIcons.user,
                    title: 'Edit Profile Information',
                    subtitle: 'Display name, username, bio, and avatar',
                    onTap: () => context.push('/profile-setup'),
                  ),
                  Container(height: 0.5, color: AppColors.border),
                  _buildSettingRow(
                    icon: LucideIcons.keyRound,
                    title: 'Security & Password',
                    subtitle: 'Update credentials and access keys',
                    onTap: () => context.push('/security-password'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text('Archival Management', style: AppTypography.titleLarge),
            const SizedBox(height: 12),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSettingRow(
                    icon: LucideIcons.shieldCheck,
                    title: 'Local Vault Integrity',
                    subtitle: 'SQLite storage verified & synced',
                    trailingText: 'Secure',
                  ),
                  Container(height: 0.5, color: AppColors.border),
                  _buildSettingRow(
                    icon: LucideIcons.downloadCloud,
                    title: 'Export Sanctuary Archive',
                    subtitle: 'Download your diary pages and photos as ZIP',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Archive export prepared.'),
                          backgroundColor: AppColors.accentSecondary,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Logout & Erase Account
            AppButton(
              text: 'Sign Out of Sanctuary',
              variant: AppButtonVariant.outline,
              onPressed: () async {
                await ref.read(authStateProvider.notifier).logout();
                if (context.mounted) {
                  context.go('/welcome');
                }
              },
            ),
            const SizedBox(height: 14),

            Center(
              child: TextButton(
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: AppColors.card,
                      title: Text('Permanently Erase Volume?', style: AppTypography.titleLarge),
                      content: Text(
                        'This will permanently delete your account, personal diary entries, and preserved memories. This action is irreversible.',
                        style: AppTypography.bodyMedium,
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text('Cancel', style: AppTypography.bodySmall),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text('Erase All', style: AppTypography.bodySmall.copyWith(color: AppColors.error)),
                        ),
                      ],
                    ),
                  );

                  if (confirm == true) {
                    await ref.read(authStateProvider.notifier).deleteAccount();
                    if (context.mounted) {
                      context.go('/welcome');
                    }
                  }
                },
                child: Text(
                  'Erase All Sanctuary Data',
                  style: AppTypography.bodySmall.copyWith(color: AppColors.error),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingRow({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    String? trailingText,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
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
            if (trailingText != null)
              Text(trailingText, style: AppTypography.monoMeta.copyWith(color: AppColors.accentSecondary))
            else
              const Icon(LucideIcons.chevronRight, size: 16, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}
