import '../entities/app_notification.dart';

abstract interface class NotificationsRepository {
  Future<List<AppNotification>> feed({bool unreadOnly = false});
  Future<int> unreadCount();
}
