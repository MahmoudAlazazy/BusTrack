import '../../../history/domain/entities/ride_history_item.dart';
import '../../../history/domain/repositories/ride_history_repository.dart';

/// The passenger's history row for one trip: a finished trip's tracker carries
/// no fare, distance or duration any more, and the completed screen shows them.
class LoadCompletedRide {
  const LoadCompletedRide(this._history);
  final RideHistoryRepository _history;

  Future<RideHistoryItem?> call(String tripId) async {
    final rides = await _history.pastRides();
    for (final ride in rides) {
      if (ride.tripId == tripId) return ride;
    }
    return null;
  }
}
