import '../../../../core/usecase/usecase.dart';
import '../repositories/trip_repository.dart';

class RateTripParams {
  const RateTripParams({required this.tripId, required this.stars, this.comment});
  final String tripId;
  final int stars;
  final String? comment;
}

/// Leaves the passenger's stars and note for the driver of a finished ride.
class RateTrip implements UseCase<void, RateTripParams> {
  const RateTrip(this._repository);
  final TripRepository _repository;

  @override
  Future<void> call(RateTripParams params) =>
      _repository.rateTrip(params.tripId, params.stars, comment: params.comment);
}
