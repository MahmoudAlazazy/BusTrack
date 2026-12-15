import 'package:flutter/foundation.dart';

import '../../../core/error/failure.dart';
import '../domain/entities/ride_history_item.dart';
import '../domain/repositories/ride_history_repository.dart';

class TripHistoryController extends ChangeNotifier {
  TripHistoryController(this._repository);

  final RideHistoryRepository _repository;

  List<RideHistoryItem> trips = const [];
  bool isLoading = false;
  Failure? error;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      trips = await _repository.pastRides();
    } catch (exception) {
      error = Failure.fromObject(exception);
      trips = const [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
