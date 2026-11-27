import '../repositories/map_repository.dart';

class RequestBus {
  final MapRepository repository;
  const RequestBus(this.repository);
  Future<bool> call(String line) => repository.requestBus(line);
}
