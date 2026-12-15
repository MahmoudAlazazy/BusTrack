import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/error/failure.dart';
import '../domain/entities/ride_tracking.dart';
import '../domain/usecases/cancel_request.dart';
import '../domain/usecases/watch_ride.dart';

/// Keeps one ride's live state fresh from the API, so the screen only renders
/// what the server says about the bus, the driver and the distance.
class RideController extends ChangeNotifier {
  RideController(
    this._watchRide,
    this._cancelRequest, {
    required this.tripId,
    this.requestId,
    this.pollInterval = const Duration(seconds: 5),
  });

  final WatchRide _watchRide;
  final CancelRequest _cancelRequest;
  final String tripId;
  final String? requestId;
  final Duration pollInterval;

  RideTracking? tracking;
  Failure? error;
  bool loading = true;
  bool cancelling = false;

  Timer? _timer;

  void start() {
    _refresh();
    _timer = Timer.periodic(pollInterval, (_) => _refresh());
  }

  Future<void> _refresh() async {
    try {
      tracking = await _watchRide(tripId);
      error = null;
      if (tracking!.tripFinished) _timer?.cancel();
    } catch (exception) {
      error = Failure.fromObject(exception);
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> cancelRide() async {
    final id = requestId;
    if (id == null || cancelling) return false;
    cancelling = true;
    notifyListeners();
    try {
      await _cancelRequest(id);
      _timer?.cancel();
      return true;
    } catch (exception) {
      error = Failure.fromObject(exception);
      return false;
    } finally {
      cancelling = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
