import '../../../../core/network/api_client.dart';
import '../../domain/entities/saved_place.dart';
import '../../domain/repositories/saved_places_repository.dart';

/// Saved places live on the server, one list per account, so they follow the
/// passenger to any phone they sign in on.
class SavedPlacesRepositoryImpl implements SavedPlacesRepository {
  SavedPlacesRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<SavedPlace>> fetchPlaces() async {
    final data = await _api.get('/passenger/places');
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .map((raw) => SavedPlace.fromJson(raw as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<SavedPlace> addPlace(String label, String address) async {
    final data = await _api.post(
      '/passenger/places',
      body: {'label': label, 'address': address},
    );
    return SavedPlace.fromJson(data);
  }

  @override
  Future<SavedPlace> updatePlace(SavedPlace place) async {
    final data = await _api.patch(
      '/passenger/places/${place.id}',
      body: {'label': place.label, 'address': place.address},
    );
    return SavedPlace.fromJson(data);
  }

  @override
  Future<void> deletePlace(String id) async {
    await _api.delete('/passenger/places/$id');
  }
}
