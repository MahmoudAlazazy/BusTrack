import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/error/failure.dart';
import '../domain/entities/bus_request.dart';
import '../domain/usecases/cancel_request.dart';
import '../domain/usecases/request_bus.dart';
import '../domain/usecases/watch_request_status.dart';

/// Creates the ride request on the server, then watches it until a driver
/// answers or the server's accept window runs out. The screen renders what this
/// exposes; it never decides the outcome itself.
class TripRequestController extends ChangeNotifier {
  TripRequestController(
    this._requestBus,
    this._watchStatus,
    this._cancelRequest, {
    this.pollInterval = const Duration(seconds: 2),
  });

  final RequestBus _requestBus;
  final WatchRequestStatus _watchStatus;
  final CancelRequest _cancelRequest;
  final Duration pollInterval;

  BusRequestStatus status = BusRequestStatus.idle;
  RideRequestStatus rideStatus = RideRequestStatus.unknown;
  String? requestId;

  /// The trip the driver accepted this request onto; the tracker opens on it.
  String? tripId;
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
        tripId = next.tripId ?? tripId;
        if (next.status != rideStatus) {
          rideStatus = next.status;
          notifyListeners();
        }
        if (next.status != RideRequestStatus.pending &&
            next.status != RideRequestStatus.unknown) {
          _timer?.cancel();
        }
      } catch (exception) {
        // A failed poll is not a failed ride: keep watching until the window ends.
        error = Failure.fromObject(exception);
        notifyListeners();
      }
    });
  }

  /// Gives up the request the passenger no longer wants.
  Future<void> cancel() async {
    final id = requestId;
    _timer?.cancel();
    if (id == null) return;
    try {
      await _cancelRequest(id);
    } catch (exception) {
      error = Failure.fromObject(exception);
    }
    rideStatus = RideRequestStatus.cancelled;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
