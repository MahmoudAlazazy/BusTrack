import 'package:flutter/foundation.dart';

import '../../../../core/error/failure.dart';
import '../domain/entities/bus.dart';
import '../domain/usecases/get_nearby_buses.dart';
import '../../../../core/usecase/usecase.dart';

class BusController extends ChangeNotifier {
  BusController(this.getNearbyBuses);

  final GetNearbyBuses getNearbyBuses;
  List<Bus> buses = const [];
  bool isLoading = false;
  Failure? error;
  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      buses = await getNearbyBuses(const NoParams());
    } catch (exception) {
      error = Failure.fromObject(exception);
      buses = const [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
