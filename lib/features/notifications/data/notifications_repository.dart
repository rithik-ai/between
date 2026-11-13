import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import '../../../shared/models/notification_model.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return NotificationsRepository(client);
});

class NotificationsRepository {
  final ApiClient _client;

  NotificationsRepository(this._client);

  Future<List<NotificationItemModel>> getNotifications() async {
    final response = await _client.get('notifications');
    final list = response['notifications'] as List? ?? [];
    return list.map((json) => NotificationItemModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<void> markAsRead(int id) async {
    await _client.put('notifications/$id/read');
  }

  Future<void> markAllAsRead() async {
    await _client.post('notifications/read-all');
  }

  Future<void> clearAll() async {
    await _client.delete('notifications');
  }
}
