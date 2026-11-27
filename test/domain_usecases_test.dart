import 'package:flutter_test/flutter_test.dart';
import 'package:bustrcker/core/usecase/usecase.dart';
import 'package:bustrcker/features/home/domain/repositories/map_repository.dart';
import 'package:bustrcker/features/home/domain/usecases/get_current_location.dart';
import 'package:bustrcker/features/home/domain/usecases/request_bus.dart';
import 'package:bustrcker/features/transport/domain/entities/bus.dart';
import 'package:bustrcker/features/transport/domain/repositories/bus_repository.dart';
import 'package:bustrcker/features/transport/domain/usecases/get_nearby_buses.dart';

class _FakeMapRepository implements MapRepository {
  bool locationRequested = false;
  String? requestedLine;

  @override
  Future<bool> requestLocationPermission() async {
    locationRequested = true;
    return true;
  }

  @override
  Future<bool> requestBus(String line) async {
    requestedLine = line;
    return line.isNotEmpty;
  }
}

class _FakeBusRepository implements BusRepository {
  @override
  List<Bus> nearbyBuses() => const [
    Bus(line: '1', route: 'Route', eta: '2 min', distance: '500 m', seats: 18),
  ];
}

void main() {
  test('GetCurrentLocation delegates to the repository', () async {
    final repository = _FakeMapRepository();

    expect(await GetCurrentLocation(repository)(), isTrue);
    expect(repository.locationRequested, isTrue);
  });

  test('RequestBus forwards the selected line', () async {
    final repository = _FakeMapRepository();

    expect(await RequestBus(repository)('245'), isTrue);
    expect(repository.requestedLine, '245');
  });

  test('GetNearbyBuses returns domain entities', () async {
    final result = await GetNearbyBuses(_FakeBusRepository())(const NoParams());

    expect(result, hasLength(1));
    expect(result.single.line, '1');
  });
}
