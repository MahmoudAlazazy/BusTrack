import '../../domain/entities/saved_place.dart';
import '../../domain/repositories/saved_places_repository.dart';

class SavedPlacesRepositoryImpl implements SavedPlacesRepository {
  final List<SavedPlace> _places = [
    const SavedPlace(name: 'المنزل', address: 'مدينة نصر، القاهرة'),
    const SavedPlace(name: 'العمل', address: 'العباسية، القاهرة'),
  ];
  @override
  List<SavedPlace> getPlaces() => List.unmodifiable(_places);
  @override
  void addPlace(SavedPlace place) => _places.add(place);

  @override
  void updatePlace(int index, SavedPlace place) => _places[index] = place;

  @override
  void deletePlace(int index) => _places.removeAt(index);
}
