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
}
