import '../../../../core/usecase/usecase.dart';
import '../entities/ride_tracking.dart';
import '../repositories/trip_repository.dart';

/// Reads where the bus I am riding actually is.
class WatchRide implements UseCase<RideTracking, String> {
  final TripRepository repository;
  const WatchRide(this.repository);

  @override
  Future<RideTracking> call(String params) => repository.trackRide(params);
}
