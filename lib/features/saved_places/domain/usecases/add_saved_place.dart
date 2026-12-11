import '../entities/saved_place.dart';
import '../repositories/saved_places_repository.dart';

class AddSavedPlace {
  const AddSavedPlace(this._repository);

  final SavedPlacesRepository _repository;

  void call(SavedPlace place) => _repository.addPlace(place);
}
