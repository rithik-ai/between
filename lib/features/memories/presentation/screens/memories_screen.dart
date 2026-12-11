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
import '../../../../core/widgets/user_avatar.dart';
import '../../../../shared/models/journal_entry_model.dart';
import '../../../../shared/models/memory_model.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../../journal/presentation/controllers/journal_controller.dart';
import '../controllers/memories_controller.dart';

class MemoriesScreen extends ConsumerStatefulWidget {
  const MemoriesScreen({super.key});

  @override
  ConsumerState<MemoriesScreen> createState() => _MemoriesScreenState();
}

class _MemoriesScreenState extends ConsumerState<MemoriesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final memoriesAsync = ref.watch(memoriesListProvider);
    final sharedThoughtsAsync = ref.watch(sharedWithMeThoughtsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CHRONOLOGICAL ARCHIVE',
              style: AppTypography.monoMeta.copyWith(
                fontSize: 9,
                letterSpacing: 1.5,
                color: AppColors.accentSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text('Memories & Moments', style: AppTypography.displaySmall.copyWith(fontSize: 20)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.plus, size: 22, color: AppColors.accentSecondary),
            tooltip: 'Preserve Memory',
            onPressed: () => context.push('/memories/create'),
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accent,
          indicatorWeight: 2,
          labelColor: AppColors.textPrimary,
          unselectedLabelColor: AppColors.textTertiary,
          labelStyle: AppTypography.titleSmall.copyWith(fontSize: 13),
          tabs: const [
            Tab(text: 'My Archives'),
            Tab(text: 'Shared With Me'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: All My Memories Timeline
          _buildMyMemoriesView(memoriesAsync),
          // Tab 2: Shared With Me (Both shared memories and shared thoughts from friends!)
          _buildSharedWithMeView(memoriesAsync, sharedThoughtsAsync),
        ],
      ),
    );
  }

  Widget _buildMyMemoriesView(AsyncValue<List<MemoryModel>> memoriesAsync) {
    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: () async => ref.invalidate(memoriesListProvider),
      child: memoriesAsync.when(
        data: (memories) {
          if (memories.isEmpty) {
            return AppEmptyState(
              icon: LucideIcons.archive,
              title: 'Your timeline is empty',
              description: 'Preserve your photographs, stories, and thoughts into your memory archive.',
              actionText: 'Preserve First Memory',
              onAction: () => context.push('/memories/create'),
            );
          }

          final grouped = <String, List<MemoryModel>>{};
          for (final m in memories) {
            final key = DateFormat('MMMM yyyy').format(m.memoryDate);
            grouped.putIfAbsent(key, () => []).add(m);
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            itemCount: grouped.length,
            itemBuilder: (ctx, idx) {
              final monthKey = grouped.keys.elementAt(idx);
              final monthMemories = grouped[monthKey]!;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Text(
                          monthKey.toUpperCase(),
                          style: AppTypography.monoMeta.copyWith(
                            fontSize: 11,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accentSecondary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Container(height: 0.5, color: AppColors.border)),
                      ],
                    ),
                  ),
                  ...monthMemories.map((m) => _buildTimelineItem(m)),
                ],
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildSharedWithMeView(
    AsyncValue<List<MemoryModel>> memoriesAsync,
    AsyncValue<List<JournalEntryModel>> sharedThoughtsAsync,
  ) {
    final user = ref.watch(authStateProvider).value;

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: () async {
        ref.invalidate(memoriesListProvider);
        ref.invalidate(sharedWithMeThoughtsProvider);
      },
      child: Builder(
        builder: (context) {
          if (sharedThoughtsAsync.isLoading && !sharedThoughtsAsync.hasValue) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(color: AppColors.accent),
              ),
            );
          }

          final sharedMemories = (memoriesAsync.value ?? []).where((m) => m.visibility != 'private').toList();
          final sharedThoughts = sharedThoughtsAsync.value ?? [];

          if (sharedMemories.isEmpty && sharedThoughts.isEmpty) {
            return const AppEmptyState(
              icon: LucideIcons.users,
              title: 'No shared moments yet',
              description: 'When you or friends in your circle share thoughts or memories, they will appear quietly here.',
            );
          }

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            children: [
              if (sharedThoughts.isNotEmpty) ...[
                Row(
                  children: [
                    const Icon(LucideIcons.feather, size: 15, color: AppColors.accentSecondary),
                    const SizedBox(width: 8),
                    Text('Shared Thoughts & Reflections', style: AppTypography.titleMedium),
                  ],
                ),
                const SizedBox(height: 10),
                ...sharedThoughts.map((t) => _buildSharedThoughtCard(t, user?.id)),
                const SizedBox(height: 20),
              ],
              if (sharedMemories.isNotEmpty) ...[
                Row(
                  children: [
                    const Icon(LucideIcons.camera, size: 15, color: AppColors.accentSecondary),
                    const SizedBox(width: 8),
                    Text('Shared Memories', style: AppTypography.titleMedium),
                  ],
                ),
                const SizedBox(height: 10),
                ...sharedMemories.map((m) => _buildTimelineItem(m)),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildSharedThoughtCard(JournalEntryModel thought, int? currentUserId) {
    final isMe = currentUserId != null && thought.userId == currentUserId;
    final authorName = isMe
        ? 'You'
        : (thought.authorDisplayName ?? thought.authorUsername ?? 'Friend');
    final shareSubtitle = isMe
        ? (thought.sharingType == 'selected'
            ? 'You shared with selected friends'
            : 'You shared with your circle')
        : '$authorName shared a thought';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        onTap: () => context.push('/journal/${thought.id}'),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UserAvatar(
                  avatarUrl: thought.authorAvatarUrl,
                  displayName: authorName,
                  radius: 15,
                  backgroundColor: AppColors.surfaceSecondary,
                  onTap: isMe
                      ? () => context.go('/profile')
                      : () => context.push('/users/${thought.userId}'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: isMe
                        ? () => context.go('/profile')
                        : () => context.push('/users/${thought.userId}'),
                    child: Text(
                      shareSubtitle,
                      style: AppTypography.titleSmall.copyWith(fontSize: 13),
                    ),
                  ),
                ),
                Text(
                  DateFormat('dd MMM').format(thought.entryDate),
                  style: AppTypography.monoMeta.copyWith(fontSize: 10),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(thought.title, style: AppTypography.titleSmall.copyWith(fontSize: 15)),
            if (thought.imageUrl != null && thought.imageUrl!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  AppConfig.buildMediaUrl(thought.imageUrl),
                  height: 190,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 140,
                    width: double.infinity,
                    color: AppColors.surfaceSecondary,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(LucideIcons.image, size: 24, color: AppColors.textTertiary),
                          const SizedBox(height: 4),
                          Text('Photo attached', style: AppTypography.monoMeta.copyWith(fontSize: 10, color: AppColors.textTertiary)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              thought.content,
              style: AppTypography.diaryText.copyWith(fontSize: 14, color: AppColors.textSecondary),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineItem(MemoryModel memory) {
    final hasImage = memory.media.isNotEmpty;
    final currentUserId = ref.watch(authStateProvider).value?.id;
    final isOwn = currentUserId != null && memory.userId == currentUserId;
    final authorLabel = isOwn
        ? (memory.visibility == 'private' ? 'Private' : 'Circle (You)')
        : 'By ${memory.authorDisplayName ?? memory.authorUsername ?? 'Friend'}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        onTap: () => context.push('/memories/${memory.id}'),
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasImage)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    AppConfig.buildMediaUrl(memory.media.first.url),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.surfaceSecondary,
                      child: const Center(
                        child: Icon(LucideIcons.image, size: 24, color: AppColors.textTertiary),
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        DateFormat('EEEE, d MMM').format(memory.memoryDate),
                        style: AppTypography.monoMeta.copyWith(fontSize: 11),
                      ),
                      GestureDetector(
                        onTap: isOwn ? null : () => context.push('/users/${memory.userId}'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isOwn ? AppColors.surfaceSecondary : AppColors.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            authorLabel,
                            style: AppTypography.monoMeta.copyWith(
                              fontSize: 10,
                              color: isOwn ? AppColors.textPrimary : AppColors.accent,
                              fontWeight: isOwn ? FontWeight.w500 : FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    memory.title,
                    style: AppTypography.titleMedium.copyWith(fontSize: 16),
                  ),
                  if (memory.description != null && memory.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      memory.description!,
                      style: AppTypography.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
