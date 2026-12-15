import '../../../../core/usecase/usecase.dart';
import '../entities/bus_request.dart';
import '../repositories/trip_repository.dart';

class WatchRequestStatus implements UseCase<RideRequestSnapshot, String> {
  final TripRepository repository;
  const WatchRequestStatus(this.repository);

  @override
  Future<RideRequestSnapshot> call(String params) => repository.requestStatus(params);
}
