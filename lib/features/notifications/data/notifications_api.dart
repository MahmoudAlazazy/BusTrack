import '../../../core/network/api_client.dart';
import '../domain/entities/app_notification.dart';

/// The notification feed, read from the API.
class NotificationsApi {
  NotificationsApi(this._api);

  final ApiClient _api;

  Future<List<AppNotification>> list({bool unreadOnly = false}) async {
    final data = await _api.get(
      '/notifications',
      query: {'filter': unreadOnly ? 'unread' : 'all'},
    );
    final items = (data['items'] as List<dynamic>? ?? const []);
    return items.map((raw) {
      final item = raw as Map<String, dynamic>;
      return AppNotification(
        title: (item['title'] as String?) ?? '',
        message: (item['body'] as String?) ?? '',
        unread: item['unread'] == true,
      );
    }).toList(growable: false);
  }

  Future<int> unreadCount() async {
    final data = await _api.get('/notifications/unread-count');
    return (data['unread_count'] as num?)?.toInt() ?? 0;
  }

  Future<void> markAllRead() => _api.post('/notifications/read-all');
}
