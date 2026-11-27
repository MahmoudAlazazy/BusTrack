import '../../../../core/usecase/usecase.dart';
import '../entities/bus.dart';
import '../repositories/bus_repository.dart';

class GetNearbyBuses implements UseCase<List<Bus>, NoParams> {
  final BusRepository repository;
  const GetNearbyBuses(this.repository);
  @override
  Future<List<Bus>> call(NoParams params) async => repository.nearbyBuses();
}
