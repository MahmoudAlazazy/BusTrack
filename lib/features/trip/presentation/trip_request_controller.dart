import 'package:flutter/foundation.dart';

import '../domain/entities/bus_request.dart';
import '../domain/usecases/request_bus.dart';

class TripRequestController extends ChangeNotifier {
  TripRequestController(this._requestBus);

  final RequestBus _requestBus;
  BusRequestStatus status = BusRequestStatus.idle;

  Future<bool> request({
    required String line,
    required String destination,
  }) async {
    status = BusRequestStatus.loading;
    notifyListeners();
    try {
      final success = await _requestBus(
        BusRequest(line: line, destination: destination),
      );
      status = success ? BusRequestStatus.accepted : BusRequestStatus.failed;
      return success;
    } catch (_) {
      status = BusRequestStatus.failed;
      rethrow;
    } finally {
      notifyListeners();
    }
  }
}
