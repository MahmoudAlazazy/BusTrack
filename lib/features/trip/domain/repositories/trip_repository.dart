import '../entities/bus_request.dart';
import '../entities/ride_tracking.dart';

abstract interface class TripRepository {
  /// Creates the ride request and returns its id, or null when the server
  /// refused it.
  Future<String?> requestBus(BusRequest request);

  /// The current state of one of my requests.
  Future<RideRequestSnapshot> requestStatus(String requestId);

  /// Drops a request that is still waiting for a driver.
  Future<void> cancelRequest(String requestId);

  /// The live state of the trip a driver accepted me onto.
  Future<RideTracking> trackRide(String tripId);
}
