import '../../../../core/usecase/usecase.dart';
import '../entities/saved_place.dart';
import '../repositories/saved_places_repository.dart';

class AddSavedPlaceParams {
  const AddSavedPlaceParams({required this.label, required this.address});
  final String label;
  final String address;
}

class AddSavedPlace implements UseCase<SavedPlace, AddSavedPlaceParams> {
  final SavedPlacesRepository repository;
  const AddSavedPlace(this.repository);
  @override
  Future<SavedPlace> call(AddSavedPlaceParams params) =>
      repository.addPlace(params.label, params.address);
}
