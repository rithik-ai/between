import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import '../../../shared/models/post_model.dart';

final postsRepositoryProvider = Provider<PostsRepository>((ref) {
  return PostsRepository(ref.watch(apiClientProvider));
});

class PostsRepository {
  final ApiClient _client;
  PostsRepository(this._client);

  Future<List<PostModel>> getFeed({int page = 1}) async {
    final res = await _client.get('posts/feed', query: {'page': page.toString()});
    final list = res['posts'] as List? ?? [];
    return list.map((j) => PostModel.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<List<PostModel>> getUserPosts(int userId) async {
    final res = await _client.get('posts/user/$userId');
    final list = res['posts'] as List? ?? [];
    return list.map((j) => PostModel.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<PostModel> createPost({String? caption, File? image}) async {
    if (image != null) {
      final file = await http.MultipartFile.fromPath('image', image.path);
      final res = await _client.uploadFiles('posts', fields: {
        if (caption != null) 'caption': caption,
      }, files: [file]);
      return PostModel.fromJson(res['post'] as Map<String, dynamic>);
    } else {
      final res = await _client.post('posts', body: {'caption': caption});
      return PostModel.fromJson(res['post'] as Map<String, dynamic>);
    }
  }

  Future<void> deletePost(int postId) async {
    await _client.delete('posts/$postId');
  }

  Future<Map<String, dynamic>> toggleLike(int postId) async {
    final res = await _client.post('posts/$postId/like');
    return res as Map<String, dynamic>;
  }

  Future<List<PostCommentModel>> getComments(int postId) async {
    final res = await _client.get('posts/$postId/comments');
    final list = res['comments'] as List? ?? [];
    return list.map((j) => PostCommentModel.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<PostCommentModel> addComment(int postId, String content) async {
    final res = await _client.post('posts/$postId/comments', body: {'content': content});
    return PostCommentModel.fromJson(res['comment'] as Map<String, dynamic>);
  }

  Future<void> deleteComment(int postId, int commentId) async {
    await _client.delete('posts/$postId/comments/$commentId');
  }
}
