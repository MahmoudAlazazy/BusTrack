import '../../domain/entities/bus_request.dart';
import '../../domain/repositories/trip_repository.dart';

class TripRepositoryImpl implements TripRepository {
  @override
  Future<bool> requestBus(BusRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return true;
  }
}
