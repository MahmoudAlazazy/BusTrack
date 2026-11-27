import '../../../../core/usecase/usecase.dart';
import '../entities/saved_place.dart';
import '../repositories/saved_places_repository.dart';

class GetSavedPlaces implements UseCase<List<SavedPlace>, NoParams> {
  final SavedPlacesRepository repository;
  const GetSavedPlaces(this.repository);
  @override
  Future<List<SavedPlace>> call(NoParams params) async =>
      repository.getPlaces();
}
