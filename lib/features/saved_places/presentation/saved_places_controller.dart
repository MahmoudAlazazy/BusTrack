import 'package:flutter/foundation.dart';

import '../../../../core/usecase/usecase.dart';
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
  bool _disposed = false;

  Future<void> load() async {
    places = await getSavedPlaces(const NoParams());
    if (_disposed) return;
    notifyListeners();
  }

  Future<void> add(SavedPlace place) async {
    addSavedPlace(place);
    await load();
  }

  Future<void> update(int index, SavedPlace place) async {
    updateSavedPlace(index, place);
    await load();
  }

  Future<void> delete(int index) async {
    deleteSavedPlace(index);
    await load();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
