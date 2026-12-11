import '../repositories/saved_places_repository.dart';

class DeleteSavedPlace {
  const DeleteSavedPlace(this._repository);

  final SavedPlacesRepository _repository;

  void call(int index) => _repository.deletePlace(index);
}
