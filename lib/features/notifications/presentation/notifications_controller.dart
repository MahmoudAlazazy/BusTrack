import 'package:flutter/foundation.dart';

import '../../../core/error/failure.dart';
import '../domain/entities/app_notification.dart';
import '../domain/repositories/notifications_repository.dart';

class NotificationsController extends ChangeNotifier {
  NotificationsController(this._repository);

  final NotificationsRepository _repository;

  List<AppNotification> items = const [];
  int unreadCount = 0;
  bool isLoading = false;
  Failure? error;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      items = await _repository.feed();
      unreadCount = await _repository.unreadCount();
    } catch (exception) {
      error = Failure.fromObject(exception);
      items = const [];
      unreadCount = 0;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Tapping a row marks it read on the server, then shows what the server now
  /// reports rather than guessing the count.
  Future<void> markRead(AppNotification notification) async {
    if (!notification.unread) return;
    try {
      await _repository.markRead(notification.id);
      items = [
        for (final item in items)
          if (item.id == notification.id) item.copyWith(unread: false) else item,
      ];
      unreadCount = await _repository.unreadCount();
      notifyListeners();
    } catch (exception) {
      error = Failure.fromObject(exception);
      notifyListeners();
    }
  }

  Future<void> markAllRead() async {
    try {
      await _repository.markAllRead();
      items = [for (final item in items) item.copyWith(unread: false)];
      unreadCount = 0;
      notifyListeners();
    } catch (exception) {
      error = Failure.fromObject(exception);
      notifyListeners();
    }
  }
}
