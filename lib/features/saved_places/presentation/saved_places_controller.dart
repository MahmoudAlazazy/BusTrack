import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/usecase/usecase.dart';
import '../domain/entities/saved_place.dart';
import '../domain/usecases/add_saved_place.dart';
import '../domain/usecases/delete_saved_place.dart';
import '../domain/usecases/get_saved_places.dart';
import '../domain/usecases/update_saved_place.dart';

class SavedPlacesController extends ChangeNotifier {
  SavedPlacesController({
    required this.getSavedPlaces,
    required this.addSavedPlace,
    required this.updateSavedPlace,
    required this.deleteSavedPlace,
  });

  final GetSavedPlaces getSavedPlaces;
  final AddSavedPlace addSavedPlace;
  final UpdateSavedPlace updateSavedPlace;
  final DeleteSavedPlace deleteSavedPlace;

  List<SavedPlace> places = const [];
  bool loading = false;
  String? error;
  bool _disposed = false;

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      places = await getSavedPlaces(const NoParams());
    } on ApiException catch (e) {
      error = e.message;
      places = const [];
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Returns the server's message when the change did not go through.
  Future<String?> add(String label, String address) async {
    try {
      await addSavedPlace(AddSavedPlaceParams(label: label, address: address));
    } on ApiException catch (e) {
      return e.message;
    }
    await load();
    return null;
  }

  Future<String?> update(SavedPlace place) async {
    try {
      await updateSavedPlace(place);
    } on ApiException catch (e) {
      return e.message;
    }
    await load();
    return null;
  }

  Future<String?> delete(String id) async {
    try {
      await deleteSavedPlace(id);
    } on ApiException catch (e) {
      return e.message;
    }
    await load();
    return null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
