import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/archival_badge.dart';
import '../../../../shared/models/journal_entry_model.dart';
import '../controllers/journal_controller.dart';

class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickFilterDate() async {
    final current = ref.read(journalFilterProvider).date ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.accent,
              surface: AppColors.surfaceRaised,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      ref.read(journalFilterProvider.notifier).update((s) => s.copyWith(date: picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(journalFilterProvider);
    final entriesAsync = ref.watch(journalListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Private Journal', style: AppTypography.displaySmall),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.penTool, size: 20),
            onPressed: () => context.push('/journal/create'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Privacy Banner
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceSecondary,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border, width: 0.8),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.shieldCheck, size: 14, color: AppColors.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Private Sanctuary: Journal entries are strictly confidential.',
                    style: AppTypography.monoMeta.copyWith(fontSize: 10, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          // Search & Calendar row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _searchController,
                    hintText: 'Search journal thoughts...',
                    prefixIcon: const Icon(LucideIcons.search, size: 18, color: AppColors.textTertiary),
                    onChanged: (val) {
                      ref.read(journalFilterProvider.notifier).update(
                            (s) => s.copyWith(search: val.trim()),
                          );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    LucideIcons.calendar,
                    size: 20,
                    color: filter.date != null ? AppColors.accent : AppColors.textTertiary,
                  ),
                  onPressed: _pickFilterDate,
                ),
                if (filter.date != null)
                  IconButton(
                    icon: const Icon(LucideIcons.x, size: 16, color: AppColors.textTertiary),
                    onPressed: () {
                      ref.read(journalFilterProvider.notifier).update((s) => s.copyWith(clearDate: true));
                    },
                  ),
              ],
            ),
          ),
          // Mood filter scroll
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              children: [
                _MoodChip(
                  label: 'All Moods',
                  isSelected: filter.mood == null,
                  onTap: () {
                    ref.read(journalFilterProvider.notifier).update((s) => s.copyWith(mood: null));
                  },
                ),
                const SizedBox(width: 8),
                ...AppConstants.moods.map((m) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _MoodChip(
                      label: m,
                      isSelected: filter.mood == m,
                      onTap: () {
                        ref.read(journalFilterProvider.notifier).update((s) => s.copyWith(mood: m));
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          const Divider(height: 12),
          // Entries list
          Expanded(
            child: RefreshIndicator(
              color: AppColors.accent,
              onRefresh: () async {
                ref.invalidate(journalListProvider);
              },
              child: entriesAsync.when(
                data: (entries) {
                  if (entries.isEmpty) {
                    return AppEmptyState(
                      icon: LucideIcons.bookOpen,
                      title: 'Your journal is quiet',
                      description: 'Put your raw thoughts into words. No one will read this but you.',
                      actionLabel: 'Write First Entry',
                      onAction: () => context.push('/journal/create'),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _JournalEntryCard(entry: entry),
                      );
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
                ),
                error: (e, _) => Center(
                  child: Text('Error loading journal: ${e.toString()}', style: AppTypography.bodySmall),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _MoodChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent : AppColors.surfaceSecondary,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.accent : AppColors.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.monoMeta.copyWith(
            color: isSelected ? AppColors.textInverse : AppColors.textSecondary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _JournalEntryCard extends StatelessWidget {
  final JournalEntryModel entry;

  const _JournalEntryCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('dd MMM yyyy • HH:mm').format(entry.entryDate);

    return AppCard(
      onTap: () => context.push('/journal/${entry.id}'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ArchivalBadge(label: entry.archivalIdentifier),
              Row(
                children: [
                  if (entry.isDraft) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceRaised,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text('DRAFT', style: AppTypography.monoMeta.copyWith(fontSize: 9)),
                    ),
                    const SizedBox(width: 6),
                  ],
                  ArchivalBadge(label: entry.mood, color: AppColors.textSecondary),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(entry.title, style: AppTypography.displaySmall.copyWith(fontSize: 18)),
          const SizedBox(height: 6),
          Text(
            entry.content,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodyMedium,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(dateStr, style: AppTypography.monoMeta),
              const Icon(LucideIcons.lock, size: 12, color: AppColors.textTertiary),
            ],
          ),
        ],
      ),
    );
  }
}
