import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:between_us/shared/models/post_model.dart';
import 'package:between_us/shared/models/story_model.dart';
import 'package:between_us/features/feed/data/posts_repository.dart';
import 'package:between_us/features/feed/data/stories_repository.dart';

// ── Feed / Posts ──────────────────────────────────────────────────────────────

final feedProvider = StateNotifierProvider<FeedNotifier, AsyncValue<List<PostModel>>>((ref) {
  return FeedNotifier(ref.watch(postsRepositoryProvider));
});

class FeedNotifier extends StateNotifier<AsyncValue<List<PostModel>>> {
  final PostsRepository _repo;

  FeedNotifier(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final posts = await _repo.getFeed();
      state = AsyncValue.data(posts);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<PostModel> createPost({String? caption, File? image}) async {
    final post = await _repo.createPost(caption: caption, image: image);
    final current = state.value ?? [];
    state = AsyncValue.data([post, ...current]);
    return post;
  }

  Future<void> deletePost(int postId) async {
    await _repo.deletePost(postId);
    final current = state.value ?? [];
    state = AsyncValue.data(current.where((p) => p.id != postId).toList());
  }

  Future<void> toggleLike(int postId) async {
    final current = state.value ?? [];
    final result = await _repo.toggleLike(postId);
    final liked = result['liked'] as bool? ?? false;
    final count = result['likes_count'] as int? ?? 0;
    state = AsyncValue.data(current.map((p) {
      if (p.id == postId) return p.copyWith(isLiked: liked, likesCount: count);
      return p;
    }).toList());
  }
}

// ── User Posts ────────────────────────────────────────────────────────────────

final userPostsProvider = FutureProvider.family<List<PostModel>, int>((ref, userId) {
  return ref.watch(postsRepositoryProvider).getUserPosts(userId);
});

// ── Stories ───────────────────────────────────────────────────────────────────

final storiesProvider = StateNotifierProvider<StoriesNotifier, AsyncValue<List<StoryGroupModel>>>((ref) {
  return StoriesNotifier(ref.watch(storiesRepositoryProvider));
});

class StoriesNotifier extends StateNotifier<AsyncValue<List<StoryGroupModel>>> {
  final StoriesRepository _repo;

  StoriesNotifier(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final groups = await _repo.getFriendsStories();
      state = AsyncValue.data(groups);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> createStory({required File image, String? caption}) async {
    await _repo.createStory(image: image, caption: caption);
    await load();
  }

  Future<void> markViewed(int storyId) async {
    await _repo.markViewed(storyId);
  }
}
