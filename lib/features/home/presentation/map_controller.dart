import 'package:flutter/foundation.dart';

import '../../../../core/error/failure.dart';
import '../domain/usecases/get_current_location.dart';
import '../domain/usecases/request_bus.dart';

class MapController extends ChangeNotifier {
  final GetCurrentLocation getCurrentLocation;
  final RequestBus requestBus;
  MapController({required this.getCurrentLocation, required this.requestBus});
  bool locating = false;
  bool requesting = false;
  Failure? error;
  String? destination;
  String? selectedLine;
  Future<void> locate() async {
    locating = true;
    error = null;
    notifyListeners();
    try {
      await getCurrentLocation();
    } catch (exception) {
      error = Failure.fromObject(exception);
      rethrow;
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
    error = null;
    notifyListeners();
    try {
      return await requestBus(line);
    } catch (exception) {
      error = Failure.fromObject(exception);
      rethrow;
    } finally {
      requesting = false;
      notifyListeners();
    }
  }
}
