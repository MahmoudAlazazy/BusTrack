import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/error/failure.dart';
import '../domain/entities/bus_request.dart';
import '../domain/repositories/trip_repository.dart';
import '../domain/usecases/request_bus.dart';
import '../domain/usecases/watch_request_status.dart';

/// Creates the ride request on the server, then watches it until a driver
/// answers or the server's accept window runs out. The screen renders what this
/// exposes; it never decides the outcome itself.
class TripRequestController extends ChangeNotifier {
  TripRequestController(
    this._requestBus,
    this._watchStatus, {
    this.pollInterval = const Duration(seconds: 2),
  });

  final RequestBus _requestBus;
  final WatchRequestStatus _watchStatus;
  final Duration pollInterval;

  BusRequestStatus status = BusRequestStatus.idle;
  RideRequestStatus rideStatus = RideRequestStatus.unknown;
  String? requestId;
  Failure? error;

  Timer? _timer;

  Future<bool> request({required String line, required String destination}) async {
    status = BusRequestStatus.loading;
    error = null;
    notifyListeners();
    try {
      final id = await _requestBus(BusRequest(line: line, destination: destination));
      if (id == null) {
        status = BusRequestStatus.failed;
        return false;
      }
      requestId = id;
      status = BusRequestStatus.accepted;
      rideStatus = RideRequestStatus.pending;
      _startWatching();
      return true;
    } catch (exception) {
      error = Failure.fromObject(exception);
      status = BusRequestStatus.failed;
      return false;
    } finally {
      notifyListeners();
    }
  }

  void _startWatching() {
    _timer?.cancel();
    _timer = Timer.periodic(pollInterval, (_) async {
      final id = requestId;
      if (id == null) return;
      try {
        final next = await _watchStatus(id);
        if (next != rideStatus) {
          rideStatus = next;
          notifyListeners();
        }
        if (next != RideRequestStatus.pending && next != RideRequestStatus.unknown) {
          _timer?.cancel();
        }
      } catch (exception) {
        // A failed poll is not a failed ride: keep watching until the window ends.
        error = Failure.fromObject(exception);
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
