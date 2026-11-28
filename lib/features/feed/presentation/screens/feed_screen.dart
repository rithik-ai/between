import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../shared/models/post_model.dart';
import '../../../../shared/models/story_model.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../../notifications/presentation/controllers/notifications_controller.dart';
import '../../data/posts_repository.dart';
import '../controllers/feed_controller.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final _commentControllers = <int, TextEditingController>{};

  @override
  void dispose() {
    for (final c in _commentControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _openCreatePost() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CreatePostSheet(
        onPost: (caption, image) async {
          try {
            await ref.read(feedProvider.notifier).createPost(caption: caption, image: image);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Post shared!'), backgroundColor: AppColors.success),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed: $e'), backgroundColor: AppColors.error),
              );
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final feedAsync = ref.watch(feedProvider);
    final storiesAsync = ref.watch(storiesProvider);
    final user = ref.watch(authStateProvider).value;
    final unread = ref.watch(unreadNotificationsCountProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'between',
          style: AppTypography.displaySmall.copyWith(
            fontSize: 24,
            color: AppColors.accent,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: Stack(clipBehavior: Clip.none, children: [
              const Icon(LucideIcons.bell, size: 22),
              if (unread > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 8, height: 8,
                    decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                  ),
                ),
            ]),
            onPressed: () => context.push('/notifications'),
          ),
          IconButton(
            icon: const Icon(LucideIcons.plusSquare, size: 22),
            onPressed: _openCreatePost,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.surfaceRaised,
        onRefresh: () async {
          ref.invalidate(feedProvider);
          ref.invalidate(storiesProvider);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // ── Stories Row ────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: storiesAsync.when(
                data: (groups) => _StoriesRow(groups: groups, currentUserId: user?.id ?? 0),
                loading: () => const SizedBox(height: 100),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),

            // ── Divider ────────────────────────────────────────────────────
            const SliverToBoxAdapter(
              child: Divider(height: 1, thickness: 0.5, color: AppColors.border),
            ),

            // ── Feed Posts ─────────────────────────────────────────────────
            feedAsync.when(
              data: (posts) {
                if (posts.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 60),
                      child: AppEmptyState(
                        icon: LucideIcons.rss,
                        title: 'Nothing in your feed yet',
                        description: 'Add friends to see their posts here.',
                        actionLabel: 'Find Friends',
                        onAction: () => context.go('/friends'),
                      ),
                    ),
                  );
                }
                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _PostCard(
                      post: posts[i],
                      currentUserId: user?.id ?? 0,
                    ),
                    childCount: posts.length,
                  ),
                );
              },
              loading: () => SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, __) => const _PostSkeleton(),
                  childCount: 3,
                ),
              ),
              error: (e, _) => SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text('Error: $e', style: AppTypography.bodySmall),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Stories Row ───────────────────────────────────────────────────────────────
class _StoriesRow extends ConsumerWidget {
  final List<StoryGroupModel> groups;
  final int currentUserId;

  const _StoriesRow({required this.groups, required this.currentUserId});

  Future<void> _addStory(BuildContext context, WidgetRef ref) async {
    try {
      final picker = ImagePicker();
      final img = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (img == null) return;

      await ref.read(storiesProvider.notifier).createStory(image: File(img.path));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Story posted!'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to post story: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 100,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          // Add story button
          _StoryAvatar(
            label: 'Your Story',
            isAddButton: true,
            onTap: () => _addStory(context, ref),
          ),
          ...groups.map((g) => _StoryAvatar(
            label: g.displayName.split(' ').first,
            avatarUrl: g.avatarUrl,
            hasUnseen: g.hasUnseen,
            onTap: () {
              context.push('/stories/${g.userId}');
            },
          )),
        ],
      ),
    );
  }
}

class _StoryAvatar extends StatelessWidget {
  final String label;
  final String? avatarUrl;
  final bool hasUnseen;
  final bool isAddButton;
  final VoidCallback onTap;

  const _StoryAvatar({
    required this.label,
    this.avatarUrl,
    this.hasUnseen = false,
    this.isAddButton = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(right: 14),
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: hasUnseen
                    ? const LinearGradient(
                        colors: [AppColors.accent, AppColors.accentSecondary],
                      )
                    : null,
                color: hasUnseen ? null : AppColors.surfaceRaised,
                border: !hasUnseen
                    ? Border.all(color: AppColors.borderStrong, width: 1.5)
                    : null,
              ),
              padding: const EdgeInsets.all(2.5),
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.surfaceSecondary,
                  shape: BoxShape.circle,
                ),
                child: isAddButton
                    ? const Center(
                        child: Icon(LucideIcons.plus, size: 22, color: AppColors.accent),
                      )
                    : avatarUrl != null
                        ? ClipOval(
                            child: Image.network(
                              '${AppConfig.mediaBaseUrl}$avatarUrl',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(
                                child: Icon(LucideIcons.user, size: 24, color: AppColors.textTertiary),
                              ),
                            ),
                          )
                        : const Center(
                            child: Icon(LucideIcons.user, size: 24, color: AppColors.textTertiary),
                          ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTypography.monoMeta.copyWith(fontSize: 10),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Post Card ─────────────────────────────────────────────────────────────────
class _PostCard extends ConsumerStatefulWidget {
  final PostModel post;
  final int currentUserId;

  const _PostCard({required this.post, required this.currentUserId});

  @override
  ConsumerState<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<_PostCard> {
  bool _showComments = false;
  final _commentController = TextEditingController();
  List<PostCommentModel> _comments = [];
  bool _loadingComments = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() => _loadingComments = true);
    try {
      final repo = ref.read(postsRepositoryProvider);
      final c = await repo.getComments(widget.post.id);
      setState(() => _comments = c);
    } finally {
      setState(() => _loadingComments = false);
    }
  }

  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    _commentController.clear();
    try {
      final repo = ref.read(postsRepositoryProvider);
      final comment = await repo.addComment(widget.post.id, text);
      setState(() => _comments.add(comment));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('dd MMM').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;

    return Container(
      margin: const EdgeInsets.only(bottom: 1),
      color: AppColors.surfaceSecondary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                _Avatar(avatarUrl: post.avatarUrl, radius: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(post.displayName, style: AppTypography.titleSmall),
                      Text('@${post.username}  ·  ${_timeAgo(post.createdAt)}',
                          style: AppTypography.monoMeta.copyWith(fontSize: 10)),
                    ],
                  ),
                ),
                if (post.userId == widget.currentUserId)
                  IconButton(
                    icon: const Icon(LucideIcons.trash2, size: 16, color: AppColors.textTertiary),
                    onPressed: () async {
                      await ref.read(feedProvider.notifier).deletePost(post.id);
                    },
                  ),
              ],
            ),
          ),

          // Image
          if (post.imageUrl != null)
            GestureDetector(
              onDoubleTap: () => ref.read(feedProvider.notifier).toggleLike(post.id),
              child: Image.network(
                '${AppConfig.mediaBaseUrl}${post.imageUrl}',
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 200,
                  color: AppColors.surfaceRaised,
                  child: const Center(
                      child: Icon(LucideIcons.image, color: AppColors.textTertiary, size: 40)),
                ),
              ),
            ),

          // Caption
          if (post.caption != null && post.caption!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                        text: '${post.displayName} ',
                        style: AppTypography.titleSmall.copyWith(fontSize: 13)),
                    TextSpan(
                        text: post.caption,
                        style: AppTypography.bodySmall.copyWith(height: 1.4)),
                  ],
                ),
              ),
            ),

          // Actions
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                _ActionButton(
                  icon: post.isLiked ? LucideIcons.heart : LucideIcons.heart,
                  color: post.isLiked ? Colors.red : AppColors.textSecondary,
                  filled: post.isLiked,
                  label: '${post.likesCount}',
                  onTap: () => ref.read(feedProvider.notifier).toggleLike(post.id),
                ),
                const SizedBox(width: 16),
                _ActionButton(
                  icon: LucideIcons.messageCircle,
                  color: AppColors.textSecondary,
                  label: '${post.commentsCount}',
                  onTap: () {
                    setState(() => _showComments = !_showComments);
                    if (_showComments && _comments.isEmpty) _loadComments();
                  },
                ),
              ],
            ),
          ),

          // Comments
          if (_showComments) ...[
            const Divider(height: 1, color: AppColors.border),
            if (_loadingComments)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2)),
              )
            else
              ..._comments.map((c) => _CommentRow(comment: c)),
            // Add comment
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      style: AppTypography.bodySmall,
                      decoration: InputDecoration(
                        hintText: 'Add a comment...',
                        hintStyle: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        filled: true,
                        fillColor: AppColors.surfaceRaised,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _addComment(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _addComment,
                    child: const Icon(LucideIcons.send, size: 20, color: AppColors.accent),
                  ),
                ],
              ),
            ),
          ],

          Container(height: 0.5, color: AppColors.border),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool filled;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    this.filled = false,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 5),
          Text(label, style: AppTypography.monoMeta),
        ],
      ),
    );
  }
}

class _CommentRow extends StatelessWidget {
  final PostCommentModel comment;
  const _CommentRow({required this.comment});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Avatar(avatarUrl: comment.avatarUrl, radius: 12),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                      text: '${comment.displayName} ',
                      style: AppTypography.monoMeta.copyWith(fontWeight: FontWeight.w600, fontSize: 11)),
                  TextSpan(
                      text: comment.content,
                      style: AppTypography.bodySmall.copyWith(fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String? avatarUrl;
  final double radius;
  const _Avatar({this.avatarUrl, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.surfaceRaised,
      child: avatarUrl != null
          ? ClipOval(
              child: Image.network(
                '${AppConfig.mediaBaseUrl}$avatarUrl',
                fit: BoxFit.cover,
                width: radius * 2,
                height: radius * 2,
                errorBuilder: (_, __, ___) =>
                    Icon(LucideIcons.user, size: radius, color: AppColors.textTertiary),
              ),
            )
          : Icon(LucideIcons.user, size: radius, color: AppColors.textTertiary),
    );
  }
}

class _PostSkeleton extends StatelessWidget {
  const _PostSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 1),
      color: AppColors.surfaceSecondary,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(width: 36, height: 36,
                    decoration: const BoxDecoration(color: AppColors.surfaceRaised, shape: BoxShape.circle)),
                const SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 120, height: 10, decoration: BoxDecoration(
                      color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 6),
                  Container(width: 80, height: 8, decoration: BoxDecoration(
                      color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(4))),
                ]),
              ],
            ),
          ),
          Container(height: 240, color: AppColors.surfaceRaised),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Container(width: double.infinity, height: 10,
                decoration: BoxDecoration(color: AppColors.surfaceRaised,
                    borderRadius: BorderRadius.circular(4))),
          ),
        ],
      ),
    );
  }
}

// ── Create Post Sheet ─────────────────────────────────────────────────────────
class _CreatePostSheet extends StatefulWidget {
  final Future<void> Function(String? caption, File? image) onPost;
  const _CreatePostSheet({required this.onPost});

  @override
  State<_CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends State<_CreatePostSheet> {
  final _captionController = TextEditingController();
  File? _image;
  bool _isPosting = false;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final img = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (img != null) setState(() => _image = File(img.path));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('New Post', style: AppTypography.titleLarge),
                IconButton(
                  icon: const Icon(LucideIcons.x, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_image != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(_image!, height: 200, width: double.infinity, fit: BoxFit.cover),
              ),
              const SizedBox(height: 10),
            ],
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderStrong),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(LucideIcons.imagePlus, size: 18, color: AppColors.accent),
                    const SizedBox(width: 8),
                    Text(_image == null ? 'Add Photo' : 'Change Photo',
                        style: AppTypography.bodySmall.copyWith(color: AppColors.accent)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _captionController,
              maxLines: 3,
              style: AppTypography.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Write a caption...',
                hintStyle: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
                filled: true,
                fillColor: AppColors.surfaceRaised,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(14),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isPosting
                    ? null
                    : () async {
                        final caption = _captionController.text.trim();
                        if (caption.isEmpty && _image == null) return;
                        setState(() => _isPosting = true);
                        await widget.onPost(caption.isEmpty ? null : caption, _image);
                        if (mounted) Navigator.pop(context);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.textInverse,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: _isPosting
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textInverse))
                    : Text('Share Post', style: AppTypography.titleSmall.copyWith(color: AppColors.textInverse)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
