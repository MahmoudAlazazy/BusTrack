import 'package:flutter/foundation.dart';

import '../domain/usecases/get_current_location.dart';
import '../domain/usecases/request_bus.dart';

class MapController extends ChangeNotifier {
  final GetCurrentLocation getCurrentLocation;
  final RequestBus requestBus;
  MapController({required this.getCurrentLocation, required this.requestBus});
  bool locating = false;
  bool requesting = false;
  String? destination;
  String? selectedLine;
  Future<void> locate() async {
    locating = true;
    notifyListeners();
    try {
      await getCurrentLocation();
    } finally {
      locating = false;
      notifyListeners();
    }
  }

  void setDestination(String value) {
    destination = value;
    notifyListeners();
  }

  Future<bool> request(String line) async {
    selectedLine = line;
    requesting = true;
    notifyListeners();
    try {
      return await requestBus(line);
    } finally {
      requesting = false;
      notifyListeners();
    }
  }
}
