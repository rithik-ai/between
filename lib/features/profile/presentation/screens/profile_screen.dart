import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/archival_badge.dart';
import '../../../../shared/models/memory_model.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../../memories/presentation/controllers/memories_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(authStateProvider);
    final user = userAsync.value;
    final List<MemoryModel> memoriesList = ref.watch(memoriesListProvider).value ?? <MemoryModel>[];

    final joinDateStr = user != null
        ? DateFormat('MMMM yyyy').format(user.createdAt)
        : '2026';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Sanctuary Profile', style: AppTypography.displaySmall),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.settings, size: 20),
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Card
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceRaised,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.borderStrong, width: 1.5),
                          image: user?.avatarUrl != null
                              ? DecorationImage(
                                  image: NetworkImage('${AppConfig.mediaBaseUrl}${user!.avatarUrl}'),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: user?.avatarUrl == null
                            ? Center(
                                child: Text(
                                  user != null && user.displayName.isNotEmpty
                                      ? user.displayName[0].toUpperCase()
                                      : 'U',
                                  style: AppTypography.displaySmall.copyWith(color: AppColors.accent),
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.displayName ?? 'Sanctuary Keeper',
                              style: AppTypography.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '@${user?.username ?? "user"}',
                              style: AppTypography.monoMeta,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Keeper since $joinDateStr',
                              style: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (user?.bio != null && user!.bio!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceRaised,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '"${user.bio}"',
                        style: AppTypography.bodySmall.copyWith(fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 14),
                  // Stats row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatColumn(
                        label: 'MEMORIES',
                        value: '${user?.memoryCount ?? memoriesList.length}',
                      ),
                      Container(width: 1, height: 28, color: AppColors.border),
                      _StatColumn(
                        label: 'COMPANIONS',
                        value: '${user?.companionCount ?? 0}',
                      ),
                      Container(width: 1, height: 28, color: AppColors.border),
                      const _StatColumn(
                        label: 'ENCRYPTION',
                        value: 'AES-256',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Edit Profile CTA
            AppButton(
              text: 'Edit Profile & Philosophy',
              variant: AppButtonVariant.secondary,
              height: 44,
              icon: LucideIcons.userCheck,
              onPressed: () => context.push('/profile-setup'),
            ),
            const SizedBox(height: 28),

            // User's Memories Archive Preview
            Text('Preserved Fragments', style: AppTypography.titleLarge),
            const SizedBox(height: 12),
            if (memoriesList.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No fragments preserved in this archive yet.',
                    style: AppTypography.bodySmall,
                  ),
                ),
              )
            else
              Column(
                children: memoriesList.take(5).map((m) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      onTap: () => context.push('/memories/${m.id}'),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          ArchivalBadge(label: m.shortRefCode),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.title, style: AppTypography.titleSmall),
                                Text(
                                  DateFormat('dd MMM yyyy').format(m.memoryDate),
                                  style: AppTypography.monoMeta,
                                ),
                              ],
                            ),
                          ),
                          const Icon(LucideIcons.chevronRight, size: 16, color: AppColors.textTertiary),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;

  const _StatColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: AppTypography.titleLarge.copyWith(color: AppColors.accent)),
        const SizedBox(height: 2),
        Text(label, style: AppTypography.monoMeta.copyWith(fontSize: 10)),
      ],
    );
  }
}
