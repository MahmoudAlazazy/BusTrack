import '../../domain/repositories/map_repository.dart';

class MapRepositoryImpl implements MapRepository {
  @override
  Future<bool> requestLocationPermission() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return true;
  }

  @override
  Future<bool> requestBus(String line) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return true;
  }
}
