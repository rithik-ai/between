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
                              onTap: () {
                                if (isSelf) {
                                  context.go('/friends');
                                } else if (isFriend) {
                                  _showUserCircleSheet(context, ref, profile.id, profile.displayName);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Connect with ${profile.displayName} first to see their circle.'),
                                      backgroundColor: AppColors.surfaceRaised,
                                    ),
                                  );
                                }
                              },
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
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'CIRCLE',
                                          style: AppTypography.monoMeta.copyWith(fontSize: 9, letterSpacing: 0.8),
                                        ),
                                        if (isFriend || isSelf) ...[
                                          const SizedBox(width: 3),
                                          const Icon(LucideIcons.chevronRight, size: 10, color: AppColors.accent),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (!isFriend && !isSelf) ...[
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              icon: const Icon(LucideIcons.userPlus, size: 16, color: AppColors.accent),
                              label: Text(
                                'Send Friend Request',
                                style: AppTypography.button.copyWith(color: AppColors.accent, fontSize: 13),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.accent),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () async {
                                try {
                                  await ref.read(companionsNotifierProvider.notifier).sendRequest(profile.username);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Friend request sent to @${profile.username}'),
                                        backgroundColor: AppColors.success,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(e.toString().replaceAll('Exception: ', '')),
                                        backgroundColor: AppColors.error,
                                      ),
                                    );
                                  }
                                }
                              },
                            ),
                          ),
                        ],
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

  void _showUserCircleSheet(
    BuildContext context,
    WidgetRef ref,
    int targetUserId,
    String displayName,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _UserCircleSheet(
        targetUserId: targetUserId,
        ownerDisplayName: displayName,
      ),
    );
  }
}

class _UserCircleSheet extends ConsumerStatefulWidget {
  final int targetUserId;
  final String ownerDisplayName;

  const _UserCircleSheet({
    required this.targetUserId,
    required this.ownerDisplayName,
  });

  @override
  ConsumerState<_UserCircleSheet> createState() => _UserCircleSheetState();
}

class _UserCircleSheetState extends ConsumerState<_UserCircleSheet> {
  final Map<int, String> _localStatusOverrides = {};

  @override
  Widget build(BuildContext context) {
    final circleAsync = ref.watch(userCircleProvider(widget.targetUserId));

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.88,
      minChildSize: 0.4,
      expand: false,
      builder: (_, scrollController) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      "${widget.ownerDisplayName}'s Circle",
                      style: AppTypography.titleLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.x, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Friends connected with ${widget.ownerDisplayName}. Tap anyone to view or send a request.',
                style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: circleAsync.when(
                  data: (members) {
                    if (members.isEmpty) {
                      return const AppEmptyState(
                        icon: LucideIcons.users,
                        title: 'Circle is empty',
                        description: 'No friends in this circle yet.',
                      );
                    }
                    return ListView.separated(
                      controller: scrollController,
                      itemCount: members.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final item = members[index];
                        final u = item.user;
                        final status = _localStatusOverrides[u.id] ?? item.relationshipStatus;

                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              UserAvatar(
                                avatarUrl: u.avatarUrl,
                                displayName: u.displayName,
                                radius: 20,
                                onTap: () {
                                  Navigator.pop(context);
                                  if (status == 'self') {
                                    context.go('/profile');
                                  } else {
                                    context.push('/users/${u.id}');
                                  }
                                },
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    Navigator.pop(context);
                                    if (status == 'self') {
                                      context.go('/profile');
                                    } else {
                                      context.push('/users/${u.id}');
                                    }
                                  },
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(u.displayName, style: AppTypography.titleSmall),
                                      Text(
                                        '@${u.username}',
                                        style: AppTypography.monoMeta.copyWith(fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _buildActionBadge(u.id, u.username, status),
                            ],
                          ),
                        );
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
                  error: (e, _) => Center(child: Text('Error loading circle: $e')),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionBadge(int userId, String username, String status) {
    switch (status) {
      case 'self':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.surfaceSecondary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('You', style: AppTypography.monoMeta.copyWith(fontSize: 11)),
        );
      case 'friend':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.check, size: 12, color: AppColors.success),
              const SizedBox(width: 4),
              Text('Friends', style: AppTypography.monoMeta.copyWith(fontSize: 11, color: AppColors.success)),
            ],
          ),
        );
      case 'request_sent':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('Requested', style: AppTypography.monoMeta.copyWith(fontSize: 11, color: AppColors.accent)),
        );
      case 'request_received':
        return TextButton(
          onPressed: () {
            Navigator.pop(context);
            context.go('/friends');
          },
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            minimumSize: Size.zero,
          ),
          child: Text('Respond', style: AppTypography.monoMeta.copyWith(fontSize: 11, color: AppColors.accent)),
        );
      default:
        return OutlinedButton.icon(
          icon: const Icon(LucideIcons.userPlus, size: 13, color: AppColors.accent),
          label: Text('Add', style: AppTypography.monoMeta.copyWith(fontSize: 11, color: AppColors.accent, fontWeight: FontWeight.w600)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppColors.accent),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            minimumSize: Size.zero,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: () async {
            setState(() => _localStatusOverrides[userId] = 'request_sent');
            try {
              await ref.read(companionsNotifierProvider.notifier).sendRequest(username);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Friend request sent to @$username'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            } catch (e) {
              if (mounted) {
                setState(() => _localStatusOverrides.remove(userId));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(e.toString().replaceAll('Exception: ', '')),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            }
          },
        );
    }
  }
}
