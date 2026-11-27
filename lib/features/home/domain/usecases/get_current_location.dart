import '../repositories/map_repository.dart';

class GetCurrentLocation {
  final MapRepository repository;
  const GetCurrentLocation(this.repository);
  Future<bool> call() => repository.requestLocationPermission();
}
