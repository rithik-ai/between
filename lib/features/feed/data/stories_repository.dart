import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import '../../../shared/models/story_model.dart';

final storiesRepositoryProvider = Provider<StoriesRepository>((ref) {
  return StoriesRepository(ref.watch(apiClientProvider));
});

class StoriesRepository {
  final ApiClient _client;
  StoriesRepository(this._client);

  Future<List<StoryGroupModel>> getFriendsStories() async {
    final res = await _client.get('stories');
    final list = res['story_groups'] as List? ?? [];
    return list.map((j) => StoryGroupModel.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<StoryModel> createStory({required File image, String? caption}) async {
    final file = await http.MultipartFile.fromPath('image', image.path);
    final res = await _client.uploadFiles('stories', fields: {
      if (caption != null) 'caption': caption,
    }, files: [file]);
    return StoryModel.fromJson(res['story'] as Map<String, dynamic>);
  }

  Future<void> markViewed(int storyId) async {
    await _client.post('stories/$storyId/view');
  }

  Future<void> deleteStory(int storyId) async {
    await _client.delete('stories/$storyId');
  }
}
