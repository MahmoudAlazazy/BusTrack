import 'package:flutter/foundation.dart';

import '../../../../core/error/failure.dart';
import '../domain/entities/bus_request.dart';
import '../domain/usecases/request_bus.dart';

class TripRequestController extends ChangeNotifier {
  TripRequestController(this._requestBus);

  final RequestBus _requestBus;
  BusRequestStatus status = BusRequestStatus.idle;
  Failure? error;

  Future<bool> request({
    required String line,
    required String destination,
  }) async {
    status = BusRequestStatus.loading;
    error = null;
    notifyListeners();
    try {
      final success = await _requestBus(
        BusRequest(line: line, destination: destination),
      );
      status = success ? BusRequestStatus.accepted : BusRequestStatus.failed;
      return success;
    } catch (exception) {
      error = Failure.fromObject(exception);
      status = BusRequestStatus.failed;
      rethrow;
    } finally {
      notifyListeners();
    }
  }
}
