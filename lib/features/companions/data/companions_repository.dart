import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import '../../../shared/models/companion_model.dart';
import '../../../shared/models/memory_model.dart';
import '../../../shared/models/user_model.dart';

final companionsRepositoryProvider = Provider<CompanionsRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return CompanionsRepository(client);
});

class CompanionsRepository {
  final ApiClient _client;

  CompanionsRepository(this._client);

  Future<List<CompanionModel>> getCompanions() async {
    final response = await _client.get('companions');
    final list = response['companions'] as List? ?? [];
    return list.map((json) => CompanionModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<List<CompanionRequestModel>> getRequests() async {
    final response = await _client.get('companions/requests');
    final list = response['requests'] as List? ?? [];
    return list.map((json) => CompanionRequestModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<void> sendRequest(String username) async {
    await _client.post('companions/requests', body: {'username': username});
  }

  Future<void> acceptRequest(int requestId) async {
    await _client.post('companions/requests/$requestId/accept');
  }

  Future<void> rejectRequest(int requestId) async {
    await _client.post('companions/requests/$requestId/reject');
  }

  Future<void> cancelRequest(int requestId) async {
    await _client.delete('companions/requests/$requestId');
  }

  Future<void> removeCompanion(int companionId) async {
    await _client.delete('companions/$companionId');
  }

  Future<List<UserModel>> searchUsers(String query) async {
    if (query.trim().isEmpty) return [];
    final response = await _client.get('companions/search', query: {'q': query});
    final list = response['users'] as List? ?? [];
    return list.map((json) => UserModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<List<MemoryModel>> getSharedMemoriesWithCompanion(int companionId) async {
    final response = await _client.get('companions/$companionId/memories');
    final list = response['memories'] as List? ?? [];
    return list.map((json) => MemoryModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<List<({UserModel user, String relationshipStatus})>> getUserCircle(int userId) async {
    final response = await _client.get('companions/$userId/circle');
    final list = response['circle'] as List? ?? [];
    return list.map((item) {
      final map = item as Map<String, dynamic>;
      return (
        user: UserModel.fromJson(map),
        relationshipStatus: (map['relationship_status'] ?? 'none').toString(),
      );
    }).toList();
  }
}
