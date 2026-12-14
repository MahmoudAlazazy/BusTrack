import '../entities/bus.dart';

abstract interface class BusRepository {
  /// Buses on the road right now, with their live position and free seats.
  Future<List<Bus>> nearbyBuses();
}
