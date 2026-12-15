import '../entities/bus_request.dart';

/// What the server says about a request the app just created.
enum RideRequestStatus { pending, accepted, declined, expired, cancelled, completed, unknown }

abstract interface class TripRepository {
  /// Creates the ride request and returns its id, or null when the server
  /// refused it.
  Future<String?> requestBus(BusRequest request);

  /// The current state of one of my requests.
  Future<RideRequestStatus> requestStatus(String requestId);
}
