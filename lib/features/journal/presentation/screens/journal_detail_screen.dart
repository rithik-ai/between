import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../controllers/journal_controller.dart';

class JournalDetailScreen extends ConsumerWidget {
  final int entryId;

  const JournalDetailScreen({super.key, required this.entryId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entryAsync = ref.watch(journalDetailProvider(entryId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: [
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
        ],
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
                const SizedBox(height: 48),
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
