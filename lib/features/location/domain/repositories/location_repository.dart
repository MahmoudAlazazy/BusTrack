import '../entities/location_point.dart';

abstract interface class LocationRepository {
  Future<LocationPoint?> getCurrentLocation();
}
