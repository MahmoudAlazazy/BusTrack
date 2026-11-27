import '../../features/home/data/repositories/map_repository_impl.dart';
import '../../features/home/domain/usecases/get_current_location.dart';
import '../../features/home/domain/usecases/request_bus.dart';
import '../../features/home/presentation/map_controller.dart';
import '../../features/transport/data/repositories/bus_repository_impl.dart';
import '../../features/transport/domain/usecases/get_nearby_buses.dart';
import '../../features/transport/presentation/bus_controller.dart';

/// Composition root for application dependencies.
/// Presentation widgets receive ready-to-use controllers instead of creating
/// concrete data-layer implementations themselves.
class AppDependencies {
  const AppDependencies._();

  static MapController createMapController() {
    final repository = MapRepositoryImpl();
    return MapController(
      getCurrentLocation: GetCurrentLocation(repository),
      requestBus: RequestBus(repository),
    );
  }

  static BusController createBusController() =>
      BusController(GetNearbyBuses(BusRepositoryImpl()));
}
