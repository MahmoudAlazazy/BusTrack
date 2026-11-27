import 'package:flutter/foundation.dart';

import '../domain/entities/bus.dart';
import '../domain/usecases/get_nearby_buses.dart';
import '../../../../core/usecase/usecase.dart';

class BusController extends ChangeNotifier {
  BusController(this.getNearbyBuses);

  final GetNearbyBuses getNearbyBuses;
  List<Bus> buses = const [];
  bool isLoading = false;
  Future<void> load() async {
    isLoading = true;
    notifyListeners();
    try {
      buses = await getNearbyBuses(const NoParams());
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
