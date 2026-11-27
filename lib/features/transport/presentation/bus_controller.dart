import 'package:flutter/foundation.dart';

import '../domain/entities/bus.dart';
import '../domain/usecases/get_nearby_buses.dart';
import '../../../../core/usecase/usecase.dart';

class BusController extends ChangeNotifier {
  BusController(this.getNearbyBuses);

  final GetNearbyBuses getNearbyBuses;
  List<Bus> buses = const [];
  bool isLoading = false;
  Object? error;
  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      buses = await getNearbyBuses(const NoParams());
    } catch (exception) {
      error = exception;
      buses = const [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
