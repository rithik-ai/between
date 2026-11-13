import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/archival_badge.dart';
import '../../../../shared/models/memory_model.dart';
import '../controllers/memories_controller.dart';

class MemoriesScreen extends ConsumerStatefulWidget {
  const MemoriesScreen({super.key});

  @override
  ConsumerState<MemoriesScreen> createState() => _MemoriesScreenState();
}

class _MemoriesScreenState extends ConsumerState<MemoriesScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(memoriesFilterProvider);
    final memoriesAsync = ref.watch(memoriesListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Archive Timeline', style: AppTypography.displaySmall),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.plus, size: 20),
            onPressed: () => context.push('/memories/create'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: AppTextField(
              controller: _searchController,
              hintText: 'Search memories, locations, or stories...',
              prefixIcon: const Icon(LucideIcons.search, size: 18, color: AppColors.textTertiary),
              onChanged: (val) {
                ref.read(memoriesFilterProvider.notifier).update(
                      (s) => s.copyWith(search: val.trim()),
                    );
              },
            ),
          ),
          // Filter Chips Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              children: [
                _FilterChip(
                  label: 'All Memories',
                  isSelected: filter.visibility == null,
                  onTap: () {
                    ref.read(memoriesFilterProvider.notifier).update(
                          (s) => s.copyWith(visibility: null),
                        );
                  },
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Private',
                  icon: LucideIcons.lock,
                  isSelected: filter.visibility == 'private',
                  onTap: () {
                    ref.read(memoriesFilterProvider.notifier).update(
                          (s) => s.copyWith(visibility: 'private'),
                        );
                  },
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Shared with Companions',
                  icon: LucideIcons.users,
                  isSelected: filter.visibility == 'companions',
                  onTap: () {
                    ref.read(memoriesFilterProvider.notifier).update(
                          (s) => s.copyWith(visibility: 'companions'),
                        );
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 12),
          // Timeline list
          Expanded(
            child: RefreshIndicator(
              color: AppColors.accent,
              onRefresh: () async {
                ref.invalidate(memoriesListProvider);
              },
              child: memoriesAsync.when(
                data: (memories) {
                  if (memories.isEmpty) {
                    return AppEmptyState(
                      icon: LucideIcons.archive,
                      title: 'No memories found',
                      description: 'Start preserving your lived moments or adjust your search filter.',
                      actionLabel: 'Preserve New Memory',
                      onAction: () => context.push('/memories/create'),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    itemCount: memories.length,
                    itemBuilder: (context, index) {
                      final memory = memories[index];
                      final isLast = index == memories.length - 1;
                      return _TimelineItem(
                        memory: memory,
                        isLast: isLast,
                      );
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
                ),
                error: (e, _) => Center(
                  child: Text('Error loading archive: ${e.toString()}', style: AppTypography.bodySmall),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    this.icon,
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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: isSelected ? AppColors.textInverse : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppTypography.monoMeta.copyWith(
                color: isSelected ? AppColors.textInverse : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final MemoryModel memory;
  final bool isLast;

  const _TimelineItem({required this.memory, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final hasMedia = memory.media.isNotEmpty;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline spine
          Column(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.background, width: 2),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.5,
                    color: AppColors.borderStrong,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          // Content card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: AppCard(
                onTap: () => context.push('/memories/${memory.id}'),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ArchivalBadge(label: memory.archivalIdentifier),
                        if (memory.visibility == 'private')
                          const Icon(LucideIcons.lock, size: 14, color: AppColors.textTertiary)
                        else if (memory.visibility == 'companions')
                          const Icon(LucideIcons.users, size: 14, color: AppColors.accent),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      memory.title,
                      style: AppTypography.displaySmall.copyWith(fontSize: 19),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      memory.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMedium,
                    ),
                    if (hasMedia) ...[
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Image.network(
                            '${AppConfig.mediaBaseUrl}${memory.media.first.url}',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: AppColors.surfaceRaised,
                              child: const Center(
                                child: Icon(LucideIcons.image, size: 28, color: AppColors.textTertiary),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (memory.tags.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: memory.tags.map((t) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceRaised,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: AppColors.borderSubtle, width: 0.5),
                            ),
                            child: Text('#$t', style: AppTypography.monoMeta.copyWith(fontSize: 10)),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (memory.location != null && memory.location!.isNotEmpty) ...[
                          const Icon(LucideIcons.mapPin, size: 12, color: AppColors.textTertiary),
                          const SizedBox(width: 4),
                          Text(memory.location!, style: AppTypography.monoMeta),
                          const Spacer(),
                        ] else ...[
                          const Spacer(),
                        ],
                        if (memory.reactionsCount > 0) ...[
                          const Icon(LucideIcons.heart, size: 12, color: AppColors.accent),
                          const SizedBox(width: 4),
                          Text('${memory.reactionsCount}', style: AppTypography.monoMeta),
                          const SizedBox(width: 10),
                        ],
                        if (memory.commentsCount > 0) ...[
                          const Icon(LucideIcons.messageSquare, size: 12, color: AppColors.textTertiary),
                          const SizedBox(width: 4),
                          Text('${memory.commentsCount}', style: AppTypography.monoMeta),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
