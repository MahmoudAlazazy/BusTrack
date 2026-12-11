import '../entities/saved_place.dart';
import '../repositories/saved_places_repository.dart';

class UpdateSavedPlace {
  const UpdateSavedPlace(this._repository);

  final SavedPlacesRepository _repository;

  void call(int index, SavedPlace place) =>
      _repository.updatePlace(index, place);
}
