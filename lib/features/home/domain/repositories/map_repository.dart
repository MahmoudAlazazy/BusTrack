abstract interface class MapRepository {
  Future<bool> requestLocationPermission();
  Future<bool> requestBus(String line);
}
