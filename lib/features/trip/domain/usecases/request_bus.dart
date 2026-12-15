import '../../../../core/usecase/usecase.dart';
import '../entities/bus_request.dart';
import '../repositories/trip_repository.dart';

class RequestBus implements UseCase<String?, BusRequest> {
  final TripRepository repository;
  const RequestBus(this.repository);

  @override
  Future<String?> call(BusRequest params) async {
    if (params.line.trim().isEmpty) {
      throw ArgumentError('A bus line is required to request a ride');
    }
    return repository.requestBus(params);
  }
}
