import '../../../../core/usecase/usecase.dart';
import '../repositories/saved_places_repository.dart';

class DeleteSavedPlace implements UseCase<void, String> {
  final SavedPlacesRepository repository;
  const DeleteSavedPlace(this.repository);
  @override
  Future<void> call(String id) => repository.deletePlace(id);
}
