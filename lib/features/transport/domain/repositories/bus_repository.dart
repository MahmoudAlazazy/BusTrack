import '../entities/bus.dart';

abstract interface class BusRepository {
  List<Bus> nearbyBuses();
}
