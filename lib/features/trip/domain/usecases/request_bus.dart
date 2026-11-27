import '../entities/bus_request.dart';
import '../repositories/trip_repository.dart';

class RequestBus {
  const RequestBus(this.repository);

  final TripRepository repository;

  Future<bool> call(BusRequest request) => repository.requestBus(request);
}
