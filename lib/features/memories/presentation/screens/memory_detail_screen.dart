import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/archival_badge.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../../shared/models/interaction_model.dart';
import '../../../../shared/models/memory_model.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../data/memories_repository.dart';
import '../controllers/memories_controller.dart';

class MemoryDetailScreen extends ConsumerStatefulWidget {
  final int memoryId;

  const MemoryDetailScreen({super.key, required this.memoryId});

  @override
  ConsumerState<MemoryDetailScreen> createState() => _MemoryDetailScreenState();
}

class _MemoryDetailScreenState extends ConsumerState<MemoryDetailScreen> {
  final _commentController = TextEditingController();
  List<CommentModel> _comments = [];
  bool _loadingComments = true;
  String? _optimisticReaction;
  int? _optimisticReactionsCount;
  bool _hasOptimisticReaction = false;
  bool _isSubmittingComment = false;
  int _activeMediaIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    try {
      final repo = ref.read(memoriesRepositoryProvider);
      final list = await repo.getComments(widget.memoryId);
      if (mounted) {
        setState(() {
          _comments = list;
          _loadingComments = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingComments = false);
    }
  }

  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSubmittingComment = true);
    try {
      final repo = ref.read(memoriesRepositoryProvider);
      final comment = await repo.addComment(widget.memoryId, text);
      _commentController.clear();
      setState(() {
        _comments.insert(0, comment);
      });
      ref.invalidate(memoryDetailProvider(widget.memoryId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not post comment: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmittingComment = false);
    }
  }

  Future<void> _toggleReaction(MemoryModel memory, String reactionType) async {
    final prevReaction = _hasOptimisticReaction ? _optimisticReaction : memory.userReaction;
    final prevCount = _hasOptimisticReaction ? (_optimisticReactionsCount ?? 0) : memory.reactionsCount;

    String? nextReaction;
    int nextCount = prevCount;
    if (prevReaction == reactionType) {
      nextReaction = null;
      nextCount = (prevCount - 1).clamp(0, 999999);
    } else {
      if (prevReaction == null) {
        nextCount = prevCount + 1;
      }
      nextReaction = reactionType;
    }

    setState(() {
      _hasOptimisticReaction = true;
      _optimisticReaction = nextReaction;
      _optimisticReactionsCount = nextCount;
    });

    try {
      final repo = ref.read(memoriesRepositoryProvider);
      await repo.toggleReaction(widget.memoryId, reactionType);
      ref.invalidate(memoryDetailProvider(widget.memoryId));
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasOptimisticReaction = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Reaction error: $e')),
        );
      }
    }
  }

  Future<void> _deleteMemory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceRaised,
        title: Text('Delete Archive Entry?', style: AppTypography.titleLarge),
        content: Text(
          'This memory will be permanently excised from your sanctuary.',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: AppTypography.bodySmall),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: AppTypography.bodySmall.copyWith(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(memoriesNotifierProvider.notifier).deleteMemory(widget.memoryId);
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final memoryAsync = ref.watch(memoryDetailProvider(widget.memoryId));
    final currentUser = ref.watch(authStateProvider).value;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: [
          memoryAsync.when(
            data: (MemoryModel memory) {
              final isOwner = currentUser != null && currentUser.id == memory.userId;
              if (!isOwner) return const SizedBox.shrink();
              return PopupMenuButton<String>(
                icon: const Icon(LucideIcons.moreVertical, size: 20),
                color: AppColors.surfaceRaised,
                onSelected: (val) {
                  if (val == 'delete') _deleteMemory();
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(LucideIcons.trash2, size: 16, color: AppColors.error),
                        const SizedBox(width: 8),
                        Text('Delete Memory', style: AppTypography.bodySmall.copyWith(color: AppColors.error)),
                      ],
                    ),
                  ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: memoryAsync.when(
        data: (MemoryModel memory) {
          final dateStr = DateFormat('EEEE, d MMMM yyyy').format(memory.memoryDate);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Archival tag & Visibility
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ArchivalBadge(label: memory.archivalIdentifier),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSecondary,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border, width: 0.8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            memory.visibility == 'private' ? LucideIcons.lock : LucideIcons.users,
                            size: 11,
                            color: memory.visibility == 'private' ? AppColors.textTertiary : AppColors.accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            memory.visibility.toUpperCase(),
                            style: AppTypography.monoMeta.copyWith(fontSize: 9),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Title
                Text(
                  memory.title,
                  style: AppTypography.displayLarge.copyWith(fontSize: 28),
                ),
                const SizedBox(height: 8),
                // Author row (clickable avatar & name -> opens user profile)
                Row(
                  children: [
                    UserAvatar(
                      avatarUrl: memory.authorAvatarUrl,
                      displayName: memory.authorDisplayName ?? memory.authorUsername ?? 'Friend',
                      radius: 16,
                      onTap: (currentUser != null && currentUser.id == memory.userId)
                          ? () => context.go('/profile')
                          : () => context.push('/users/${memory.userId}'),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: (currentUser != null && currentUser.id == memory.userId)
                          ? () => context.go('/profile')
                          : () => context.push('/users/${memory.userId}'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (currentUser != null && currentUser.id == memory.userId)
                                ? 'You'
                                : (memory.authorDisplayName ?? memory.authorUsername ?? 'Friend'),
                            style: AppTypography.titleSmall.copyWith(fontSize: 13),
                          ),
                          Text(
                            dateStr,
                            style: AppTypography.monoMeta.copyWith(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (memory.location != null && memory.location!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(LucideIcons.mapPin, size: 13, color: AppColors.textTertiary),
                      const SizedBox(width: 4),
                      Text(memory.location!, style: AppTypography.monoMeta),
                    ],
                  ),
                ],
                const SizedBox(height: 20),

                // Media Gallery
                if (memory.media.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Column(
                      children: [
                        AspectRatio(
                          aspectRatio: 16 / 10,
                          child: PageView.builder(
                            itemCount: memory.media.length,
                            onPageChanged: (idx) => setState(() => _activeMediaIndex = idx),
                            itemBuilder: (ctx, i) {
                              final item = memory.media[i];
                              return Image.network(
                                AppConfig.buildMediaUrl(item.url),
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Container(
                                    color: AppColors.surfaceRaised,
                                    child: const Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.accent,
                                      ),
                                    ),
                                  );
                                },
                                errorBuilder: (_, __, ___) => Container(
                                  color: AppColors.surfaceRaised,
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(LucideIcons.imageOff, size: 32, color: AppColors.textTertiary),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Unable to load photo',
                                          style: AppTypography.caption.copyWith(color: AppColors.textTertiary),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        if (memory.media.length > 1) ...[
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              memory.media.length,
                              (i) => Container(
                                width: 6,
                                height: 6,
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _activeMediaIndex == i ? AppColors.accent : AppColors.borderStrong,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Editorial Story text
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    memory.description,
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 16,
                      height: 1.7,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Tags
                if (memory.tags.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: memory.tags.map((t) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSecondary,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border, width: 0.8),
                        ),
                        child: Text('#$t', style: AppTypography.monoMeta),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                ],

                const Divider(),
                const SizedBox(height: 16),

                // 5 Emoji Reactions Row
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['😂', '❤️', '😭', '🥲', '👏'].map((emoji) {
                    final activeReaction = _hasOptimisticReaction ? _optimisticReaction : memory.userReaction;
                    final activeCount = _hasOptimisticReaction
                        ? (_optimisticReactionsCount ?? memory.reactionsCount)
                        : memory.reactionsCount;
                    final isSelected = activeReaction == emoji;
                    return GestureDetector(
                      onTap: () => _toggleReaction(memory, emoji),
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
                            if (isSelected && activeCount > 0) ...[
                              const SizedBox(width: 5),
                              Text(
                                '$activeCount',
                                style: AppTypography.monoMeta.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.accent,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 28),

                // Comments Section
                Text('Companions & Dialogue', style: AppTypography.titleLarge),
                const SizedBox(height: 12),
                // Comment input
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _commentController,
                        hintText: 'Share a gentle thought...',
                        maxLines: 2,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      child: IconButton(
                        icon: _isSubmittingComment
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
                              )
                            : const Icon(LucideIcons.send, size: 20, color: AppColors.accent),
                        onPressed: _isSubmittingComment ? null : _addComment,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Comment list
                if (_loadingComments)
                  const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
                else if (_comments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No words exchanged yet. Break the silence gently.',
                      style: AppTypography.bodySmall,
                    ),
                  )
                else
                  Column(
                    children: _comments.map((comment) {
                      final isCommentAuthor = currentUser != null && currentUser.id == comment.userId;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AppCard(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  GestureDetector(
                                    onTap: isCommentAuthor
                                        ? () => context.go('/profile')
                                        : () => context.push('/users/${comment.userId}'),
                                    child: Row(
                                      children: [
                                        UserAvatar(
                                          avatarUrl: comment.authorAvatarUrl,
                                          displayName: comment.authorName,
                                          radius: 12,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          comment.authorName,
                                          style: AppTypography.titleSmall.copyWith(fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Text(
                                        DateFormat('d MMM, HH:mm').format(comment.createdAt),
                                        style: AppTypography.monoMeta.copyWith(fontSize: 10),
                                      ),
                                      if (isCommentAuthor) ...[
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () async {
                                            final repo = ref.read(memoriesRepositoryProvider);
                                            await repo.deleteComment(widget.memoryId, comment.id);
                                            _loadComments();
                                          },
                                          child: const Icon(LucideIcons.trash2, size: 13, color: AppColors.error),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                comment.content,
                                style: AppTypography.bodyMedium.copyWith(color: AppColors.textPrimary),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
        ),
        error: (e, _) => Center(
          child: Text('Failed to load memory: ${e.toString()}'),
        ),
      ),
    );
  }
}

class _ReactionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final int? count;
  final VoidCallback onTap;

  const _ReactionPill({
    required this.label,
    required this.icon,
    required this.isSelected,
    this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentMuted : AppColors.surfaceSecondary,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.accent : AppColors.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? AppColors.accent : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              count != null && count! > 0 ? '$label $count' : label,
              style: AppTypography.monoMeta.copyWith(
                color: isSelected ? AppColors.accent : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
