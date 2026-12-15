import '../../../../core/usecase/usecase.dart';
import '../entities/saved_place.dart';
import '../repositories/saved_places_repository.dart';

class UpdateSavedPlace implements UseCase<SavedPlace, SavedPlace> {
  final SavedPlacesRepository repository;
  const UpdateSavedPlace(this.repository);
  @override
  Future<SavedPlace> call(SavedPlace place) => repository.updatePlace(place);
}
