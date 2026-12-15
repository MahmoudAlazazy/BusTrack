import '../../../../core/network/api_client.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';

class NotificationsApiRepository implements NotificationsRepository {
  NotificationsApiRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<AppNotification>> feed({bool unreadOnly = false}) async {
    final data = await _api.get(
      '/notifications',
      query: {'filter': unreadOnly ? 'unread' : 'all'},
    );
    final items = (data['items'] as List<dynamic>? ?? const []);
    return items.map((raw) {
      final row = raw as Map<String, dynamic>;
      return AppNotification(
        id: (row['id'] as String?) ?? '',
        title: (row['title'] as String?) ?? '',
        message: (row['body'] as String?) ?? '',
        unread: row['unread'] == true,
      );
    }).toList(growable: false);
  }

  @override
  Future<int> unreadCount() async {
    final data = await _api.get('/notifications/unread-count');
    final value = data['unread_count'];
    return value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  }

  @override
  Future<void> markRead(String id) async {
    if (id.isEmpty) return;
    await _api.post('/notifications/$id/read');
  }

  @override
  Future<void> markAllRead() async {
    await _api.post('/notifications/read-all');
  }
}
