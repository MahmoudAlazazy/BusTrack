import '../entities/bus_request.dart';

abstract interface class TripRepository {
  Future<bool> requestBus(BusRequest request);
}
