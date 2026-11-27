import '../entities/bus.dart';

abstract class BusRepository {
  List<Bus> nearbyBuses();
}
