import '../repositories/map_repository.dart';

class RequestBus {
  final MapRepository repository;
  const RequestBus(this.repository);
  Future<bool> call(String line) {
    final normalizedLine = line.trim();
    if (normalizedLine.isEmpty) return Future.value(false);
    return repository.requestBus(normalizedLine);
  }
}
