import '../../features/chat/data/repositories/chat_api_repository.dart';
import '../../features/chat/domain/repositories/chat_repository.dart';
import '../../features/location/data/repositories/location_repository_impl.dart';
import '../../features/location/domain/usecases/get_current_location.dart'
    as location;
import '../../features/transport/data/repositories/bus_api_repository.dart';
import '../../features/transport/domain/usecases/get_nearby_buses.dart';
import '../../features/transport/presentation/bus_controller.dart';
import '../../features/trip/data/repositories/trip_api_repository.dart';
import '../../features/trip/domain/usecases/cancel_request.dart' as trip_cancel;
import '../../features/trip/domain/usecases/request_bus.dart' as trip;
import '../../features/trip/domain/usecases/watch_request_status.dart';
import '../../features/trip/domain/usecases/watch_ride.dart';
import '../../features/trip/presentation/ride_controller.dart';
import '../../features/trip/presentation/trip_request_controller.dart';
import '../../features/saved_places/data/repositories/saved_places_repository_impl.dart';
import '../../features/saved_places/domain/repositories/saved_places_repository.dart';
import '../../features/saved_places/domain/usecases/add_saved_place.dart';
import '../../features/saved_places/domain/usecases/delete_saved_place.dart';
import '../../features/saved_places/domain/usecases/get_saved_places.dart';
import '../../features/saved_places/domain/usecases/update_saved_place.dart';
import '../../features/saved_places/presentation/saved_places_controller.dart';
import '../media/image_picker_service.dart';
import '../network/api_client.dart';
import '../../features/support/data/support_api.dart';
import '../../features/auth/data/auth_api.dart';
import '../../features/notifications/data/repositories/notifications_api_repository.dart';
import '../../features/notifications/domain/repositories/notifications_repository.dart';
import '../../features/notifications/presentation/notifications_controller.dart';
import '../../features/history/data/repositories/ride_history_api_repository.dart';
import '../../features/history/domain/repositories/ride_history_repository.dart';
import '../../features/history/presentation/trip_history_controller.dart';
import '../../features/trip/domain/usecases/rate_trip.dart';
import '../../features/trip/presentation/trip_rating_controller.dart';
import '../../features/trip/domain/usecases/load_completed_ride.dart';

/// Composition root for application dependencies.
/// Presentation widgets receive ready-to-use controllers instead of creating
/// concrete data-layer implementations themselves.
class AppDependencies {
  const AppDependencies._();

  // The composition root owns application-scoped dependencies. Keeping these
  // instances here prevents screens from silently getting different in-memory
  // repositories and makes the lifetime of shared state explicit.
  /// One HTTP client for the whole app: it owns the token and the session.
  static final ApiClient apiClient = ApiClient();
  static final AuthApi authApi = AuthApi(apiClient);
  static final NotificationsRepository notificationsRepository = NotificationsApiRepository(apiClient);
  static final RideHistoryRepository rideHistoryRepository = RideHistoryApiRepository(apiClient);
  static final ChatRepository chatRepository = ChatApiRepository(apiClient);
  static final SupportApi supportApi = SupportApi(apiClient);

  static final _busRepository = BusApiRepository(apiClient);
  static const _locationRepository = LocationRepositoryImpl();
  static final _savedPlacesRepository = SavedPlacesRepositoryImpl(apiClient);
  static final _tripRepository = TripApiRepository(apiClient);


  static BusController createBusController() =>
      BusController(GetNearbyBuses(_busRepository));

  static location.GetCurrentLocation createGetCurrentLocation() =>
      location.GetCurrentLocation(_locationRepository);

  static SavedPlacesRepository createSavedPlacesRepository() =>
      _savedPlacesRepository;

  static SavedPlacesController createSavedPlacesController() {
    return SavedPlacesController(
      getSavedPlaces: GetSavedPlaces(_savedPlacesRepository),
      addSavedPlace: AddSavedPlace(_savedPlacesRepository),
      updateSavedPlace: UpdateSavedPlace(_savedPlacesRepository),
      deleteSavedPlace: DeleteSavedPlace(_savedPlacesRepository),
    );
  }

  static TripRequestController createTripRequestController() =>
      TripRequestController(
        trip.RequestBus(_tripRepository),
        WatchRequestStatus(_tripRepository),
        trip_cancel.CancelRequest(_tripRepository),
      );

  static TripRatingController createTripRatingController(String tripId) =>
      TripRatingController(rateTrip: RateTrip(_tripRepository), tripId: tripId);

  static RideController createRideController({
    required String tripId,
    String? requestId,
  }) =>
      RideController(
        WatchRide(_tripRepository),
        trip_cancel.CancelRequest(_tripRepository),
        LoadCompletedRide(rideHistoryRepository),
        tripId: tripId,
        requestId: requestId,
      );

  static NotificationsController createNotificationsController() =>
      NotificationsController(notificationsRepository);

  static TripHistoryController createTripHistoryController() =>
      TripHistoryController(rideHistoryRepository);

  static ImagePickerService createImagePickerService() =>
      ImagePickerServiceImpl();
}
