import '../../../../core/usecase/usecase.dart';
import '../repositories/trip_repository.dart';

/// Drops a request the server has not handed to a driver yet.
class CancelRequest implements UseCase<void, String> {
  final TripRepository repository;
  const CancelRequest(this.repository);

  @override
  Future<void> call(String params) async {
    if (params.trim().isEmpty) return;
    await repository.cancelRequest(params);
  }
}
