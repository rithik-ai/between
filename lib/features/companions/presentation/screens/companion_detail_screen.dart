import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/archival_badge.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../controllers/companions_controller.dart';

class CompanionDetailScreen extends ConsumerWidget {
  final int companionId;

  const CompanionDetailScreen({super.key, required this.companionId});

  Future<void> _removeCompanion(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceRaised,
        title: Text('Remove Friend?', style: AppTypography.titleLarge),
        content: Text(
          'This person will no longer be able to see memories shared with your circle.',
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
    final currentUser = ref.watch(authStateProvider).value;
    final isSelf = currentUser != null && currentUser.id == companionId;
    final companionsList = ref.watch(companionsListProvider).value ?? [];
    final isFriend = companionsList.any((c) => c.companionId == companionId);
    final profileAsync = ref.watch(userProfileProvider(companionId));
    final sharedMemoriesAsync = (isFriend && !isSelf)
        ? ref.watch(companionSharedMemoriesProvider(companionId))
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Circle Profile',
          style: AppTypography.displaySmall.copyWith(fontSize: 18),
        ),
        actions: [
          if (isFriend && !isSelf)
            IconButton(
              icon: const Icon(LucideIcons.userMinus, size: 18, color: AppColors.error),
              tooltip: 'Remove Friend',
              onPressed: () => _removeCompanion(context, ref),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: profileAsync.when(
        data: (profile) {
          final sharedCount = sharedMemoriesAsync?.value?.length ?? profile.memoryCount;
          return RefreshIndicator(
            color: AppColors.accent,
            onRefresh: () async {
              ref.invalidate(userProfileProvider(companionId));
              if (isFriend) {
                ref.invalidate(companionSharedMemoriesProvider(companionId));
              }
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Profile Hero Card ──────────────────────────────────────
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        UserAvatar(
                          avatarUrl: profile.avatarUrl,
                          displayName: profile.displayName,
                          radius: 40,
                          showBorder: true,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          profile.displayName,
                          style: AppTypography.titleLarge.copyWith(fontSize: 20),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '@${profile.username}',
                          style: AppTypography.monoMeta.copyWith(
                            color: AppColors.accentSecondary,
                            fontSize: 12,
                          ),
                        ),
                        if (profile.bio != null && profile.bio!.trim().isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              '"${profile.bio!.trim()}"',
                              style: AppTypography.diaryText.copyWith(
                                fontSize: 14,
                                fontStyle: FontStyle.italic,
                                color: AppColors.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Container(height: 0.5, color: AppColors.border),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                Text(
                                  '$sharedCount',
                                  style: AppTypography.displaySmall.copyWith(fontSize: 20),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'SHARED MEMORIES',
                                  style: AppTypography.monoMeta.copyWith(fontSize: 9, letterSpacing: 0.8),
                                ),
                              ],
                            ),
                            Container(width: 1, height: 28, color: AppColors.border),
                            InkWell(
                              onTap: () => context.go('/friends'),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                child: Column(
                                  children: [
                                    Text(
                                      '${profile.companionCount}',
                                      style: AppTypography.displaySmall.copyWith(fontSize: 20),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'CIRCLE',
                                      style: AppTypography.monoMeta.copyWith(fontSize: 9, letterSpacing: 0.8),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text('Shared Memories', style: AppTypography.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    isFriend
                        ? 'Memories ${profile.displayName} has shared with your circle. Private diary pages remain private.'
                        : 'Connect with ${profile.displayName} to see memories they share with their circle.',
                    style: AppTypography.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  if (!isFriend && !isSelf)
                    const AppEmptyState(
                      icon: LucideIcons.lock,
                      title: 'Private Circle',
                      description: 'Accept or send a friend request to view shared memories.',
                    )
                  else if (sharedMemoriesAsync != null)
                    sharedMemoriesAsync.when(
                      data: (memories) {
                        if (memories.isEmpty) {
                          return const AppEmptyState(
                            icon: LucideIcons.archive,
                            title: 'No shared memories yet',
                            description: 'Shared memories will appear here once preserved with circle visibility.',
                          );
                        }
                        return Column(
                          children: memories.map((m) {
                            final hasImg = m.media.isNotEmpty;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: AppCard(
                                onTap: () => context.push('/memories/${m.id}'),
                                padding: EdgeInsets.zero,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (hasImg)
                                      ClipRRect(
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                                        child: AspectRatio(
                                          aspectRatio: 16 / 9,
                                          child: Image.network(
                                            AppConfig.buildMediaUrl(m.media.first.url),
                                            fit: BoxFit.cover,
                                            loadingBuilder: (context, child, progress) {
                                              if (progress == null) return child;
                                              return Container(
                                                color: AppColors.surfaceSecondary,
                                                child: const Center(
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: AppColors.accent,
                                                  ),
                                                ),
                                              );
                                            },
                                            errorBuilder: (_, __, ___) => Container(
                                              color: AppColors.surfaceSecondary,
                                              child: const Center(
                                                child: Icon(LucideIcons.imageOff, size: 24, color: AppColors.textTertiary),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    Padding(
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
                                          if (m.description.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              m.description,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.bodySmall,
                                            ),
                                          ],
                                        ],
                                      ),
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
                      error: (e, _) => Center(child: Text('Error loading shared memories: $e')),
                    ),
                  const SizedBox(height: 36),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Unable to load profile: $e', style: AppTypography.bodyMedium),
          ),
        ),
      ),
    );
  }
}
