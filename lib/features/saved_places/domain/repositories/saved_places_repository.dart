import '../entities/saved_place.dart';

abstract class SavedPlacesRepository {
  List<SavedPlace> getPlaces();
  void addPlace(SavedPlace place);
}
