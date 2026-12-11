import '../entities/saved_place.dart';

abstract interface class SavedPlacesRepository {
  List<SavedPlace> getPlaces();
  void addPlace(SavedPlace place);
  void updatePlace(int index, SavedPlace place);
  void deletePlace(int index);
}
