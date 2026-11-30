import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import '../../../shared/models/interaction_model.dart';
import '../../../shared/models/memory_model.dart';

final memoriesRepositoryProvider = Provider<MemoriesRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return MemoriesRepository(client);
});

class MemoriesRepository {
  final ApiClient _client;

  MemoriesRepository(this._client);

  Future<List<MemoryModel>> getMemories({
    String? search,
    String? tag,
    String? visibility,
    String? sort,
  }) async {
    final query = <String, dynamic>{
      if (search != null && search.isNotEmpty) 'search': search,
      if (tag != null && tag.isNotEmpty) 'tag': tag,
      if (visibility != null && visibility.isNotEmpty) 'visibility': visibility,
      if (sort != null && sort.isNotEmpty) 'sort': sort,
    };

    final response = await _client.get('memories', query: query);
    final list = response['memories'] as List? ?? [];
    return list.map((json) => MemoryModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<MemoryModel> getMemoryById(int id) async {
    final response = await _client.get('memories/$id');
    return MemoryModel.fromJson(response['memory'] as Map<String, dynamic>);
  }

  Future<MemoryModel> createMemory({
    required String title,
    required String description,
    required DateTime memoryDate,
    String? location,
    String visibility = 'private',
    List<String> tags = const [],
    List<XFile> mediaFiles = const [],
  }) async {
    final fields = <String, String>{
      'title': title,
      'description': description,
      'memory_date': memoryDate.toIso8601String(),
      'visibility': visibility,
      'tags': tags.join(','),
      if (location != null && location.isNotEmpty) 'location': location,
    };

    final files = <http.MultipartFile>[];
    for (int i = 0; i < mediaFiles.length; i++) {
      final xfile = mediaFiles[i];
      final bytes = await xfile.readAsBytes();
      final rawName = xfile.name.isNotEmpty
          ? xfile.name
          : 'memory_${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
      final ext = rawName.contains('.') ? rawName.split('.').last.toLowerCase() : 'jpg';
      final subType = (ext == 'png') ? 'png' : (ext == 'webp' ? 'webp' : 'jpeg');
      final multipart = http.MultipartFile.fromBytes(
        'media',
        bytes,
        filename: rawName,
        contentType: MediaType('image', subType),
      );
      files.add(multipart);
    }

    final response = await _client.uploadFiles('memories', fields: fields, files: files);
    return MemoryModel.fromJson(response['memory'] as Map<String, dynamic>);
  }

  Future<MemoryModel> updateMemory(
    int id, {
    String? title,
    String? description,
    DateTime? memoryDate,
    String? location,
    String? visibility,
    List<String>? tags,
  }) async {
    final body = <String, dynamic>{
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (memoryDate != null) 'memory_date': memoryDate.toIso8601String(),
      if (location != null) 'location': location,
      if (visibility != null) 'visibility': visibility,
      if (tags != null) 'tags': tags.join(','),
    };

    final response = await _client.put('memories/$id', body: body);
    return MemoryModel.fromJson(response['memory'] as Map<String, dynamic>);
  }

  Future<void> deleteMemory(int id) async {
    await _client.delete('memories/$id');
  }

  Future<List<CommentModel>> getComments(int memoryId) async {
    final response = await _client.get('memories/$memoryId/comments');
    final list = response['comments'] as List? ?? [];
    return list.map((json) => CommentModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<CommentModel> addComment(int memoryId, String content) async {
    final response = await _client.post('memories/$memoryId/comments', body: {
      'content': content,
    });
    return CommentModel.fromJson(response['comment'] as Map<String, dynamic>);
  }

  Future<void> deleteComment(int memoryId, int commentId) async {
    await _client.delete('memories/$memoryId/comments/$commentId');
  }

  Future<Map<String, dynamic>> toggleReaction(int memoryId, String reactionType) async {
    final response = await _client.post('memories/$memoryId/reactions', body: {
      'reaction_type': reactionType,
    });
    return response as Map<String, dynamic>;
  }
}
