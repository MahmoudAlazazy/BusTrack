import '../entities/saved_place.dart';

abstract interface class SavedPlacesRepository {
  Future<List<SavedPlace>> fetchPlaces();
  Future<SavedPlace> addPlace(String label, String address);
  Future<SavedPlace> updatePlace(SavedPlace place);
  Future<void> deletePlace(String id);
}
