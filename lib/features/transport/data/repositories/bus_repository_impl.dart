import '../../domain/entities/bus.dart';
import '../../domain/repositories/bus_repository.dart';

class BusRepositoryImpl implements BusRepository {
  @override
  List<Bus> nearbyBuses() => const [
    Bus(
      line: '245',
      route: 'Midan El Tahrir',
      eta: '8 min',
      distance: '1.2 km',
      seats: 18,
    ),
    Bus(
      line: '132',
      route: 'Midan El Tahrir',
      eta: '10 min',
      distance: '1.8 km',
      seats: 12,
    ),
    Bus(
      line: '78',
      route: 'Midan El Tahrir',
      eta: '12 min',
      distance: '2.1 km',
      seats: 24,
    ),
  ];
}
