import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/archival_badge.dart';
import '../../../../core/widgets/quick_create_sheet.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../../journal/presentation/controllers/journal_controller.dart';
import '../../../memories/presentation/controllers/memories_controller.dart';
import '../../../notifications/presentation/controllers/notifications_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userState = ref.watch(authStateProvider);
    final user = userState.value;
    final memoriesState = ref.watch(memoriesListProvider);
    final journalState = ref.watch(journalListProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    final todayFormatted = DateFormat('EEEE, d MMMM yyyy').format(DateTime.now());

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              todayFormatted.toUpperCase(),
              style: AppTypography.monoMeta.copyWith(fontSize: 10, letterSpacing: 0.5),
            ),
            const SizedBox(height: 2),
            Text(
              user != null ? user.displayName : 'Sanctuary',
              style: AppTypography.displaySmall.copyWith(fontSize: 20),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(LucideIcons.bell, size: 20),
                if (unreadCount > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () => context.push('/notifications'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.surfaceRaised,
        onRefresh: () async {
          ref.invalidate(memoriesListProvider);
          ref.invalidate(journalListProvider);
          ref.invalidate(notificationsListProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Quiet Daily Reflection Card
              AppCard(
                backgroundColor: AppColors.surfaceRaised,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(LucideIcons.sparkles, size: 14, color: AppColors.accent),
                        const SizedBox(width: 8),
                        Text(
                          'DAILY REFLECTION',
                          style: AppTypography.monoLabel.copyWith(fontSize: 10),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '"What made you pause today, even for just a second?"',
                      style: AppTypography.displaySmall.copyWith(
                        fontSize: 18,
                        fontStyle: FontStyle.italic,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: () => context.push('/journal/create'),
                      child: Row(
                        children: [
                          Text(
                            'Record your thought',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(LucideIcons.arrowRight, size: 14, color: AppColors.accent),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Quick Actions Bar
              Row(
                children: [
                  Expanded(
                    child: _QuickActionTile(
                      icon: LucideIcons.camera,
                      label: 'Preserve Memory',
                      onTap: () => context.push('/memories/create'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickActionTile(
                      icon: LucideIcons.penTool,
                      label: 'Write Journal',
                      onTap: () => context.push('/journal/create'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Recent Memories Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recent Memories', style: AppTypography.titleLarge),
                  GestureDetector(
                    onTap: () => context.go('/memories'),
                    child: Text(
                      'View all',
                      style: AppTypography.bodySmall.copyWith(color: AppColors.accent),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              memoriesState.when(
                data: (memories) {
                  if (memories.isEmpty) {
                    return AppCard(
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(LucideIcons.image, size: 28, color: AppColors.textTertiary),
                            const SizedBox(height: 10),
                            Text(
                              'No memories recorded yet',
                              style: AppTypography.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Preserve a photo, conversation, or moment in time.',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: memories.take(3).map((m) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _MemoryHomeCard(memory: m),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
                  ),
                ),
                error: (e, _) => AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Text('Could not load memories: ${e.toString()}', style: AppTypography.bodySmall),
                ),
              ),
              const SizedBox(height: 28),

              // Recent Journal Entries Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Private Journal', style: AppTypography.titleLarge),
                  GestureDetector(
                    onTap: () => context.go('/journal'),
                    child: Text(
                      'View all',
                      style: AppTypography.bodySmall.copyWith(color: AppColors.accent),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              journalState.when(
                data: (entries) {
                  if (entries.isEmpty) {
                    return AppCard(
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(LucideIcons.book, size: 28, color: AppColors.textTertiary),
                            const SizedBox(height: 10),
                            Text(
                              'Your journal is empty',
                              style: AppTypography.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Write down raw thoughts that stay only with you.',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: entries.take(3).map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          onTap: () => context.push('/journal/${entry.id}'),
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                margin: const EdgeInsets.only(top: 6),
                                decoration: const BoxDecoration(
                                  color: AppColors.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(entry.title, style: AppTypography.titleSmall),
                                        ArchivalBadge(label: entry.mood),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      entry.content,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.bodySmall,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      entry.archivalIdentifier,
                                      style: AppTypography.monoMeta,
                                    ),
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
                loading: () => const SizedBox.shrink(),
                error: (e, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: AppColors.accent),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.titleSmall.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemoryHomeCard extends StatelessWidget {
  final dynamic memory;

  const _MemoryHomeCard({required this.memory});

  @override
  Widget build(BuildContext context) {
    final hasMedia = memory.media.isNotEmpty;

    return AppCard(
      onTap: () => context.push('/memories/${memory.id}'),
      padding: const EdgeInsets.all(14),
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
          const SizedBox(height: 10),
          Text(memory.title, style: AppTypography.titleMedium),
          const SizedBox(height: 4),
          Text(
            memory.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall,
          ),
          if (hasMedia) ...[
            const SizedBox(height: 12),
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
                      child: Icon(LucideIcons.image, size: 24, color: AppColors.textTertiary),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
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
                const SizedBox(width: 12),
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
    );
  }
}
