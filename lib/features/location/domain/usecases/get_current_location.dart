import '../entities/location_point.dart';
import '../repositories/location_repository.dart';

class GetCurrentLocation {
  const GetCurrentLocation(this._repository);

  final LocationRepository _repository;

  Future<LocationPoint?> call() => _repository.getCurrentLocation();
}
