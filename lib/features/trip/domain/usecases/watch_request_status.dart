import '../../../../core/usecase/usecase.dart';
import '../repositories/trip_repository.dart';

class WatchRequestStatus implements UseCase<RideRequestStatus, String> {
  final TripRepository repository;
  const WatchRequestStatus(this.repository);

  @override
  Future<RideRequestStatus> call(String params) => repository.requestStatus(params);
}
