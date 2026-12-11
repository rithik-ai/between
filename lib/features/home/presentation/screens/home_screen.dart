import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../../shared/models/journal_entry_model.dart';
import '../../../../shared/models/memory_model.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../../journal/presentation/controllers/journal_controller.dart';
import '../../../memories/presentation/controllers/memories_controller.dart';
import '../../../notifications/presentation/controllers/notifications_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(authStateProvider);
    final user = userAsync.value;
    final journalAsync = ref.watch(journalListProvider);
    final memoriesAsync = ref.watch(memoriesListProvider);
    final sharedThoughtsAsync = ref.watch(sharedWithMeThoughtsProvider);
    final unreadNotifs = ref.watch(unreadNotificationsCountProvider);

    final now = DateTime.now();
    final todayFormatted = DateFormat('EEEE, MMMM d').format(now);
    final greeting = _getGreeting(now.hour);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              todayFormatted.toUpperCase(),
              style: AppTypography.monoMeta.copyWith(
                fontSize: 10,
                letterSpacing: 1.2,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Between Us',
              style: AppTypography.displaySmall.copyWith(
                fontSize: 20,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          if (kIsWeb)
            TextButton.icon(
              icon: const Icon(LucideIcons.download, size: 14, color: AppColors.accent),
              label: Text(
                'Get App',
                style: AppTypography.button.copyWith(
                  fontSize: 12,
                  color: AppColors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () => launchUrl(
                Uri.parse(AppConfig.apkDownloadUrl),
                mode: LaunchMode.externalApplication,
              ),
            ),
          IconButton(
            icon: Badge(
              isLabelVisible: unreadNotifs > 0,
              label: Text(
                '$unreadNotifs',
                style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
              ),
              backgroundColor: AppColors.accent,
              child: const Icon(LucideIcons.bell, size: 20),
            ),
            tooltip: 'Activity',
            onPressed: () => context.push('/notifications'),
          ),
          IconButton(
            icon: const Icon(LucideIcons.settings, size: 20),
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.card,
        onRefresh: () async {
          ref.invalidate(journalListProvider);
          ref.invalidate(memoriesListProvider);
          ref.invalidate(sharedWithMeThoughtsProvider);
          ref.invalidate(unreadNotificationsCountProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Personalized Welcome Header ──────────────────────────────────
              Text(
                '$greeting, ${user?.displayName ?? "friend"}.',
                style: AppTypography.displayMedium.copyWith(
                  fontSize: 26,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Take a quiet breath. Preserving today’s thoughts and gentle moments.',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),

              // ── Primary Writing Area: Warm Diary Prompt Card ─────────────────
              AppCard(
                onTap: () => context.push('/journal/create'),
                padding: const EdgeInsets.all(22),
                backgroundColor: AppColors.card,
                borderColor: AppColors.border,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Center(
                                child: Icon(LucideIcons.penTool, size: 16, color: AppColors.accent),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'DAILY REFLECTION',
                              style: AppTypography.monoMeta.copyWith(
                                fontSize: 10,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accentSecondary,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Private',
                          style: AppTypography.monoMeta.copyWith(
                            fontSize: 10,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'What felt meaningful today?',
                      style: AppTypography.displaySmall.copyWith(
                        fontSize: 20,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pen a thought, record an encounter, or write without filter. Tap to open the diary editor...',
                      style: AppTypography.diaryText.copyWith(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            _buildMoodDot(AppColors.moodCalm, 'Calm'),
                            const SizedBox(width: 8),
                            _buildMoodDot(AppColors.moodGrateful, 'Grateful'),
                            const SizedBox(width: 8),
                            _buildMoodDot(AppColors.moodHappy, 'Joy'),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Text(
                                'Write Entry',
                                style: AppTypography.button.copyWith(fontSize: 12, color: Colors.white),
                              ),
                              const SizedBox(width: 4),
                              const Icon(LucideIcons.arrowRight, size: 14, color: Colors.white),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // ── On This Day Section (Minimal, Warm) ──────────────────────────
              _buildOnThisDaySection(context, memoriesAsync, now),
              const SizedBox(height: 28),

              // ── Circle Shared Thoughts (Prominently visible when friends share) ──
              _buildSharedThoughtsSection(context, ref, sharedThoughtsAsync, user?.id),

              // ── Recent Diary Entries (Last 24 Hours Only; older live in History) ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recent Diary Pages', style: AppTypography.titleLarge),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.push('/journal'),
                        child: Text(
                          'History',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      GestureDetector(
                        onTap: () => context.push('/journal/create'),
                        child: Text(
                          '+ New Page',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.accentSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              journalAsync.when(
                data: (entries) {
                  final cutoff = DateTime.now().subtract(const Duration(hours: 24));
                  final recentEntries = entries
                      .where((e) => e.createdAt.isAfter(cutoff))
                      .toList();

                  if (recentEntries.isEmpty) {
                    return AppCard(
                      onTap: entries.isNotEmpty ? () => context.push('/journal') : null,
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(LucideIcons.feather, size: 28, color: AppColors.textTertiary),
                            const SizedBox(height: 8),
                            Text(
                              entries.isEmpty ? 'Your diary is quiet' : 'No pages in the last 24 hours',
                              style: AppTypography.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              entries.isEmpty
                                  ? 'Write your first thoughts to begin your personal volume.'
                                  : 'Older diary pages are safely stored in History. Tap to view.',
                              textAlign: TextAlign.center,
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: recentEntries.take(3).map((entry) => _buildJournalCard(context, entry)).toList(),
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(color: AppColors.accent),
                  ),
                ),
                error: (e, _) => Center(child: Text('Error: $e')),
              ),
              const SizedBox(height: 28),

              // ── Recent Memories (Warm Editorial Cards) ───────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recent Memories', style: AppTypography.titleLarge),
                  GestureDetector(
                    onTap: () => context.push('/memories/create'),
                    child: Text(
                      '+ Preserve',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.accentSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              memoriesAsync.when(
                data: (memories) {
                  final ownMemories = memories
                      .where((m) => user == null || m.userId == user.id)
                      .toList();
                  if (ownMemories.isEmpty) {
                    return AppCard(
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(LucideIcons.camera, size: 28, color: AppColors.textTertiary),
                            const SizedBox(height: 8),
                            Text('No memories preserved yet', style: AppTypography.titleSmall),
                            const SizedBox(height: 4),
                            Text(
                              'Capture a moment, photo, or note to look back upon.',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: ownMemories
                        .take(3)
                        .map((mem) => _buildMemoryCard(context, mem, user?.id))
                        .toList(),
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(color: AppColors.accent),
                  ),
                ),
                error: (e, _) => Center(child: Text('Error: $e')),
              ),
              const SizedBox(height: 36),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMoodDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: AppTypography.monoMeta.copyWith(fontSize: 10)),
      ],
    );
  }

  Widget _buildOnThisDaySection(
    BuildContext context,
    AsyncValue<List<MemoryModel>> memoriesAsync,
    DateTime now,
  ) {
    return memoriesAsync.when(
      data: (memories) {
        // Find memories from previous years on the same day/month, or a past memory
        final onThisDay = memories.where((m) {
          return m.memoryDate.month == now.month &&
              m.memoryDate.day == now.day &&
              m.memoryDate.year != now.year;
        }).toList();

        final memoryToShow = onThisDay.isNotEmpty
            ? onThisDay.first
            : (memories.isNotEmpty ? memories.last : null);

        if (memoryToShow == null) return const SizedBox.shrink();

        final yearsAgo = now.year - memoryToShow.memoryDate.year;
        final timeLabel = yearsAgo > 0 ? '$yearsAgo year${yearsAgo > 1 ? "s" : ""} ago today' : 'From your archives';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(LucideIcons.sparkles, size: 15, color: AppColors.accent),
                const SizedBox(width: 8),
                Text('On This Day', style: AppTypography.titleLarge),
              ],
            ),
            const SizedBox(height: 10),
            AppCard(
              onTap: () => context.push('/memories/${memoryToShow.id}'),
              padding: const EdgeInsets.all(16),
              backgroundColor: AppColors.surfaceSecondary.withValues(alpha: 0.5),
              borderColor: AppColors.border,
              child: Row(
                children: [
                  if (memoryToShow.media.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        AppConfig.buildMediaUrl(memoryToShow.media.first.url),
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 72,
                          height: 72,
                          color: AppColors.surfaceSecondary,
                          child: const Icon(LucideIcons.image, size: 20, color: AppColors.textTertiary),
                        ),
                      ),
                    )
                  else
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Center(
                        child: Icon(LucideIcons.bookmark, size: 22, color: AppColors.accent),
                      ),
                    ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          timeLabel.toUpperCase(),
                          style: AppTypography.monoMeta.copyWith(
                            fontSize: 10,
                            letterSpacing: 0.8,
                            color: AppColors.accentSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          memoryToShow.title,
                          style: AppTypography.titleSmall.copyWith(fontSize: 15),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (memoryToShow.description != null && memoryToShow.description!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            memoryToShow.description!,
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
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildJournalCard(BuildContext context, JournalEntryModel entry) {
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
                      style: AppTypography.monoMeta.copyWith(
                        fontSize: 10,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              entry.title,
              style: AppTypography.titleMedium.copyWith(fontSize: 16),
            ),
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
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemoryCard(BuildContext context, MemoryModel memory, [int? currentUserId]) {
    final hasImage = memory.media.isNotEmpty;
    final isOwn = currentUserId == null || memory.userId == currentUserId;
    final badgeText = isOwn
        ? (memory.visibility == 'private' ? 'Personal' : 'Shared with Circle')
        : 'By ${memory.authorDisplayName ?? memory.authorUsername ?? 'Friend'}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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
                        DateFormat('dd MMMM yyyy').format(memory.memoryDate),
                        style: AppTypography.monoMeta.copyWith(fontSize: 11),
                      ),
                      Text(
                        badgeText,
                        style: AppTypography.monoMeta.copyWith(
                          fontSize: 10,
                          color: isOwn && memory.visibility == 'private'
                              ? AppColors.textTertiary
                              : AppColors.accentSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    memory.title,
                    style: AppTypography.titleMedium,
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

  Widget _buildSharedThoughtsSection(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<JournalEntryModel>> sharedThoughtsAsync,
    int? currentUserId,
  ) {
    return sharedThoughtsAsync.when(
      data: (allShared) {
        if (allShared.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(LucideIcons.feather, size: 18, color: AppColors.accent),
                    const SizedBox(width: 8),
                    Text('Shared By Your Circle', style: AppTypography.titleLarge),
                  ],
                ),
                GestureDetector(
                  onTap: () => context.push('/memories'),
                  child: Text(
                    'View All',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.accentSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...allShared.take(5).map((entry) {
              final isMe = currentUserId != null && entry.userId == currentUserId;
              final authorName = isMe
                  ? 'You'
                  : (entry.authorDisplayName ?? entry.authorUsername ?? 'Friend');

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  onTap: () => context.push('/journal/${entry.id}'),
                  padding: const EdgeInsets.all(16),
                  backgroundColor: AppColors.card,
                  borderColor: AppColors.accent.withValues(alpha: 0.25),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          UserAvatar(
                            avatarUrl: entry.authorAvatarUrl,
                            displayName: authorName,
                            radius: 15,
                            backgroundColor: AppColors.surfaceSecondary,
                            onTap: isMe
                                ? () => context.go('/profile')
                                : () => context.push('/users/${entry.userId}'),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: GestureDetector(
                              onTap: isMe
                                  ? () => context.go('/profile')
                                  : () => context.push('/users/${entry.userId}'),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    authorName,
                                    style: AppTypography.titleSmall.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    isMe
                                        ? (entry.sharingType == 'selected' ? 'Shared with selected' : 'Shared with circle')
                                        : 'Shared with circle • ${DateFormat("MMM d, h:mm a").format(entry.entryDate)}',
                                    style: AppTypography.caption.copyWith(color: AppColors.textTertiary, fontSize: 10),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (entry.mood != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSecondary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                entry.mood!,
                                style: AppTypography.caption.copyWith(fontSize: 10, color: AppColors.accent),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(entry.title, style: AppTypography.titleMedium.copyWith(fontSize: 15)),
                      const SizedBox(height: 4),
                      Text(
                        entry.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.diaryText.copyWith(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                      ),
                      if (entry.imageUrl != null && entry.imageUrl!.isNotEmpty) ...[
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
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: ['😂', '❤️', '😭', '🥲', '👏'].map((emoji) {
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
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.accent.withValues(alpha: 0.16)
                                    : AppColors.surfaceSecondary,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected ? AppColors.accent : AppColors.border,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(emoji, style: const TextStyle(fontSize: 14)),
                                  if (count > 0) ...[
                                    const SizedBox(width: 4),
                                    Text(
                                      '$count',
                                      style: AppTypography.monoMeta.copyWith(
                                        fontSize: 11,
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
                  ),
                ),
              );
            }),
            const SizedBox(height: 20),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  String _getGreeting(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
