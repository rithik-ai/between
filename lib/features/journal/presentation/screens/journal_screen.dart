import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../shared/models/journal_entry_model.dart';
import '../controllers/journal_controller.dart';

class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final journalAsync = ref.watch(journalListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PERSONAL VOLUME',
              style: AppTypography.monoMeta.copyWith(
                fontSize: 9,
                letterSpacing: 1.5,
                color: AppColors.accentSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text('Diary History', style: AppTypography.displaySmall.copyWith(fontSize: 20)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.plus, size: 22, color: AppColors.accentSecondary),
            tooltip: 'New Diary Page',
            onPressed: () => context.push('/journal/create'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
              style: AppTypography.bodyMedium.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search your diary history...',
                hintStyle: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
                prefixIcon: const Icon(LucideIcons.search, size: 18, color: AppColors.textTertiary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(LucideIcons.x, size: 16, color: AppColors.textTertiary),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.surfaceSecondary,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.accent),
                ),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.accent,
              onRefresh: () async => ref.invalidate(journalListProvider),
              child: journalAsync.when(
                data: (entries) {
                  final filtered = _searchQuery.isEmpty
                      ? entries
                      : entries.where((e) {
                          return e.title.toLowerCase().contains(_searchQuery) ||
                              e.content.toLowerCase().contains(_searchQuery) ||
                              (e.mood ?? '').toLowerCase().contains(_searchQuery);
                        }).toList();

                  if (filtered.isEmpty) {
                    return AppEmptyState(
                      icon: LucideIcons.bookOpen,
                      title: _searchQuery.isEmpty ? 'No diary pages yet' : 'No matching pages',
                      description: _searchQuery.isEmpty
                          ? 'Every diary page you write will be preserved chronologically here.'
                          : 'Try searching with a different keyword.',
                      actionText: _searchQuery.isEmpty ? 'Write First Page' : null,
                      onAction: _searchQuery.isEmpty ? () => context.push('/journal/create') : null,
                    );
                  }

                  final grouped = <String, List<JournalEntryModel>>{};
                  for (final entry in filtered) {
                    final key = DateFormat('MMMM yyyy').format(entry.entryDate);
                    grouped.putIfAbsent(key, () => []).add(entry);
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    itemCount: grouped.keys.length,
                    itemBuilder: (ctx, idx) {
                      final month = grouped.keys.elementAt(idx);
                      final monthEntries = grouped[month]!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10, top: 6),
                            child: Text(
                              month.toUpperCase(),
                              style: AppTypography.monoMeta.copyWith(
                                fontSize: 11,
                                letterSpacing: 1.4,
                                color: AppColors.accentSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          ...monthEntries.map((entry) => _buildHistoryCard(context, entry)),
                          const SizedBox(height: 12),
                        ],
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
                error: (e, _) => Center(child: Text('Error loading history: $e')),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(BuildContext context, JournalEntryModel entry) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: () => context.push('/journal/${entry.id}'),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateFormat('dd MMM yyyy • hh:mm a').format(entry.entryDate),
                  style: AppTypography.monoMeta.copyWith(fontSize: 11),
                ),
                if (entry.mood != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      entry.mood!,
                      style: AppTypography.monoMeta.copyWith(fontSize: 10, color: AppColors.textPrimary),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(entry.title, style: AppTypography.titleMedium.copyWith(fontSize: 16)),
            if (entry.imageUrl != null && entry.imageUrl!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  AppConfig.buildMediaUrl(entry.imageUrl),
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              entry.content,
              style: AppTypography.diaryText.copyWith(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
