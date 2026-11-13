import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/archival_badge.dart';
import '../controllers/journal_controller.dart';

class JournalDetailScreen extends ConsumerWidget {
  final int entryId;

  const JournalDetailScreen({super.key, required this.entryId});

  Future<void> _deleteEntry(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceRaised,
        title: Text('Burn this Page?', style: AppTypography.titleLarge),
        content: Text(
          'This private journal entry will be permanently deleted from your sanctuary.',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Keep', style: AppTypography.bodySmall),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: AppTypography.bodySmall.copyWith(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(journalNotifierProvider.notifier).deleteEntry(entryId);
      if (context.mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entryAsync = ref.watch(journalDetailProvider(entryId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.trash2, size: 18, color: AppColors.error),
            onPressed: () => _deleteEntry(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: entryAsync.when(
        data: (entry) {
          final dateStr = DateFormat('EEEE, d MMMM yyyy • HH:mm').format(entry.entryDate);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ArchivalBadge(label: entry.archivalIdentifier),
                    Row(
                      children: [
                        const Icon(LucideIcons.lock, size: 13, color: AppColors.textTertiary),
                        const SizedBox(width: 8),
                        ArchivalBadge(label: entry.mood),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  entry.title,
                  style: AppTypography.displayLarge.copyWith(fontSize: 28),
                ),
                const SizedBox(height: 8),
                Text(dateStr, style: AppTypography.monoMeta),
                const SizedBox(height: 28),
                const Divider(),
                const SizedBox(height: 24),
                // Journal Content in editorial Newsreader font
                Text(
                  entry.content,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 16,
                    height: 1.8,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 60),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
        ),
        error: (e, _) => Center(
          child: Text('Could not load entry: ${e.toString()}'),
        ),
      ),
    );
  }
}
