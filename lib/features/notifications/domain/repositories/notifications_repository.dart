import '../entities/app_notification.dart';

abstract interface class NotificationsRepository {
  Future<List<AppNotification>> feed({bool unreadOnly = false});
  Future<int> unreadCount();

  /// Marks one notification read on the server.
  Future<void> markRead(String id);

  /// Marks every notification read on the server.
  Future<void> markAllRead();
}
