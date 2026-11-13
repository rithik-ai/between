import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/archival_badge.dart';
import '../controllers/companions_controller.dart';

class CompanionDetailScreen extends ConsumerWidget {
  final int companionId;

  const CompanionDetailScreen({super.key, required this.companionId});

  Future<void> _removeCompanion(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceRaised,
        title: Text('Sever Companion Bond?', style: AppTypography.titleLarge),
        content: Text(
          'This user will no longer be able to see shared memories between you.',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: AppTypography.bodySmall),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Remove', style: AppTypography.bodySmall.copyWith(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(companionsNotifierProvider.notifier).removeCompanion(companionId);
      if (context.mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sharedMemoriesAsync = ref.watch(companionSharedMemoriesProvider(companionId));
    final companionsList = ref.watch(companionsListProvider).value ?? [];
    final companionItem = companionsList.where((c) => c.companionId == companionId).firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.userMinus, size: 18, color: AppColors.error),
            onPressed: () => _removeCompanion(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.surfaceSecondary,
                    child: Text(
                      companionItem?.companionUser.displayName.isNotEmpty == true
                          ? companionItem!.companionUser.displayName[0].toUpperCase()
                          : 'C',
                      style: AppTypography.displaySmall.copyWith(color: AppColors.accent),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    companionItem?.companionUser.displayName ?? 'Companion',
                    style: AppTypography.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '@${companionItem?.companionUser.username ?? ""}',
                    style: AppTypography.monoMeta,
                  ),
                  if (companionItem?.companionUser.bio != null &&
                      companionItem!.companionUser.bio!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      '"${companionItem.companionUser.bio!}"',
                      style: AppTypography.bodySmall.copyWith(fontStyle: FontStyle.italic),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Divider(),
            const SizedBox(height: 16),
            Text('Shared Archive', style: AppTypography.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Memories visible within this circle of trust.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: 16),
            sharedMemoriesAsync.when(
              data: (memories) {
                if (memories.isEmpty) {
                  return const AppEmptyState(
                    icon: LucideIcons.archive,
                    title: 'No shared memories yet',
                    description: 'Memories created with "Companions" visibility will be chronicled here.',
                  );
                }
                return Column(
                  children: memories.map((m) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        onTap: () => context.push('/memories/${m.id}'),
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                ArchivalBadge(label: m.archivalIdentifier),
                                const Icon(LucideIcons.users, size: 14, color: AppColors.accent),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(m.title, style: AppTypography.titleMedium),
                            const SizedBox(height: 4),
                            Text(
                              m.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
              ),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ],
        ),
      ),
    );
  }
}
