import '../entities/ride_history_item.dart';

abstract interface class RideHistoryRepository {
  /// The signed-in passenger's past rides, newest first.
  Future<List<RideHistoryItem>> pastRides();
}
