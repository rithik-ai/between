import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/notification_model.dart';
import '../../data/notifications_repository.dart';

final notificationsListProvider = FutureProvider.autoDispose<List<NotificationItemModel>>((ref) async {
  final repo = ref.watch(notificationsRepositoryProvider);
  return repo.getNotifications();
});

final unreadNotificationsCountProvider = Provider.autoDispose<int>((ref) {
  final asyncNotifications = ref.watch(notificationsListProvider);
  return asyncNotifications.maybeWhen(
    data: (list) => list.where((n) => !n.isRead).length,
    orElse: () => 0,
  );
});

class NotificationsNotifier extends StateNotifier<AsyncValue<void>> {
  final NotificationsRepository _repo;
  final Ref _ref;

  NotificationsNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<void> markAsRead(int id) async {
    try {
      await _repo.markAsRead(id);
      _ref.invalidate(notificationsListProvider);
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    try {
      await _repo.markAllAsRead();
      _ref.invalidate(notificationsListProvider);
    } catch (_) {}
  }

  Future<void> clearAll() async {
    try {
      await _repo.clearAll();
      _ref.invalidate(notificationsListProvider);
    } catch (_) {}
  }
}

final notificationsNotifierProvider =
    StateNotifierProvider<NotificationsNotifier, AsyncValue<void>>((ref) {
  final repo = ref.watch(notificationsRepositoryProvider);
  return NotificationsNotifier(repo, ref);
});
