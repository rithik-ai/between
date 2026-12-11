import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../controllers/journal_controller.dart';

class JournalDetailScreen extends ConsumerWidget {
  final int entryId;

  const JournalDetailScreen({super.key, required this.entryId});

  static const List<String> _reactionEmojis = ['😂', '❤️', '😭', '🥲', '👏'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entryAsync = ref.watch(journalDetailProvider(entryId));
    final currentUser = ref.watch(authStateProvider).value;
    final isOwner = entryAsync.hasValue &&
        entryAsync.value != null &&
        currentUser != null &&
        entryAsync.value!.userId == currentUser.id;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: isOwner
            ? [
                IconButton(
                  icon: const Icon(LucideIcons.pencil, size: 18),
                  tooltip: 'Edit Page',
                  onPressed: () {
                    context.push('/journal/edit/$entryId');
                  },
                ),
                IconButton(
                  icon: const Icon(LucideIcons.trash2, size: 18, color: AppColors.error),
                  tooltip: 'Delete Entry',
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        backgroundColor: AppColors.card,
                        title: Text('Delete this diary entry?', style: AppTypography.titleLarge),
                        content: Text(
                          'This entry will be permanently erased from your personal volume.',
                          style: AppTypography.bodyMedium,
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text('Cancel', style: AppTypography.bodySmall),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text('Delete', style: AppTypography.bodySmall.copyWith(color: AppColors.error)),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await ref.read(journalNotifierProvider.notifier).deleteEntry(entryId);
                      if (context.mounted) context.pop();
                    }
                  },
                ),
                const SizedBox(width: 8),
              ]
            : null,
      ),
      body: entryAsync.when(
        data: (entry) {
          if (entry == null) {
            return const Center(child: Text('Entry not found'));
          }
          final formattedDate = DateFormat('EEEE, MMMM d, yyyy').format(entry.entryDate);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      formattedDate.toUpperCase(),
                      style: AppTypography.monoMeta.copyWith(
                        fontSize: 11,
                        letterSpacing: 1.0,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (entry.mood != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSecondary,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          entry.mood!,
                          style: AppTypography.monoMeta.copyWith(
                            fontSize: 11,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                if (!isOwner) ...[
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => context.push('/users/${entry.userId}'),
                    child: Row(
                      children: [
                        UserAvatar(
                          avatarUrl: entry.authorAvatarUrl,
                          displayName: entry.authorDisplayName ?? entry.authorUsername ?? 'Friend',
                          radius: 15,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          entry.authorDisplayName ?? entry.authorUsername ?? 'Friend',
                          style: AppTypography.titleSmall.copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  entry.title,
                  style: AppTypography.displayMedium.copyWith(fontSize: 28),
                ),
                if (entry.imageUrl != null && entry.imageUrl!.trim().isNotEmpty) ...[
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      AppConfig.buildMediaUrl(entry.imageUrl),
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 180,
                        width: double.infinity,
                        color: AppColors.surfaceSecondary,
                        child: const Center(
                          child: Icon(LucideIcons.image, size: 28, color: AppColors.textTertiary),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Container(height: 0.5, color: AppColors.border),
                const SizedBox(height: 20),
                Text(
                  entry.content,
                  style: AppTypography.diaryText,
                ),
                if (entry.sharingType != 'private' || !isOwner) ...[
                  const SizedBox(height: 28),
                  Container(height: 0.5, color: AppColors.border),
                  const SizedBox(height: 16),
                  Text(
                    'React to this thought',
                    style: AppTypography.monoMeta.copyWith(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _reactionEmojis.map((emoji) {
                      final optimistic = ref.watch(optimisticJournalReactionsProvider)[entry.id];
                      final counts = optimistic != null ? optimistic.counts : entry.reactionCounts;
                      final userReaction = optimistic != null ? optimistic.userReaction : entry.userReaction;
                      final count = counts[emoji] ?? 0;
                      final isSelected = userReaction == emoji;
                      return GestureDetector(
                        onTap: () => ref
                            .read(journalNotifierProvider.notifier)
                            .toggleReaction(entry, emoji),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.accent.withValues(alpha: 0.16)
                                : AppColors.surfaceSecondary,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected ? AppColors.accent : AppColors.border,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(emoji, style: const TextStyle(fontSize: 16)),
                              if (count > 0) ...[
                                const SizedBox(width: 5),
                                Text(
                                  '$count',
                                  style: AppTypography.monoMeta.copyWith(
                                    fontSize: 12,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: isSelected ? AppColors.accent : AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 36),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Volume Entry • ${entry.shortRefCode}',
                      style: AppTypography.monoMeta.copyWith(fontSize: 10),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
