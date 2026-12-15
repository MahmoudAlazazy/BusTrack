import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:bustrcker/core/usecase/usecase.dart';
import 'package:bustrcker/features/trip/domain/entities/bus_request.dart';
import 'package:bustrcker/features/trip/domain/entities/ride_tracking.dart';
import 'package:bustrcker/features/trip/domain/repositories/trip_repository.dart';
import 'package:bustrcker/features/trip/domain/usecases/cancel_request.dart';
import 'package:bustrcker/features/trip/domain/usecases/request_bus.dart';
import 'package:bustrcker/features/trip/domain/usecases/watch_request_status.dart';
import 'package:bustrcker/features/trip/domain/usecases/watch_ride.dart';
import 'package:bustrcker/features/transport/domain/entities/bus.dart';
import 'package:bustrcker/features/transport/domain/repositories/bus_repository.dart';
import 'package:bustrcker/features/transport/domain/usecases/get_nearby_buses.dart';
import 'package:bustrcker/core/settings/app_settings_controller.dart';
import 'package:bustrcker/core/settings/settings_storage.dart';
import 'package:bustrcker/features/saved_places/domain/entities/saved_place.dart';
import 'package:bustrcker/features/saved_places/domain/repositories/saved_places_repository.dart';
import 'package:bustrcker/features/saved_places/domain/usecases/add_saved_place.dart';
import 'package:bustrcker/features/saved_places/domain/usecases/delete_saved_place.dart';
import 'package:bustrcker/features/saved_places/domain/usecases/get_saved_places.dart';
import 'package:bustrcker/features/saved_places/domain/usecases/update_saved_place.dart';
import 'package:bustrcker/features/saved_places/presentation/saved_places_controller.dart';

class _FakeSettingsStorage implements SettingsStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

class _FakeTripRepository implements TripRepository {
  String? requestedLine;
  String? cancelledId;
  RideRequestStatus status = RideRequestStatus.pending;
  String? tripId;

  @override
  Future<String?> requestBus(BusRequest request) async {
    requestedLine = request.line;
    return request.line.isEmpty ? null : 'request-1';
  }

  @override
  Future<RideRequestSnapshot> requestStatus(String requestId) async =>
      RideRequestSnapshot(id: requestId, status: status, tripId: tripId);

  @override
  Future<void> cancelRequest(String requestId) async => cancelledId = requestId;

  @override
  Future<void> rateTrip(String tripId, int stars, {String? comment}) async {}

  @override
  Future<RideTracking> trackRide(String tripId) async => RideTracking(
        tripId: tripId,
        status: 'active',
        routeId: 'route-1',
        routeName: 'خط الجامعة',
        routeCode: 'R1',
        driverName: 'أحمد محمد علي',
        driverPhone: '01000000001',
        plate: 'أ ب ج 1234',
        model: 'تويوتا كوستر',
        locationStale: false,
        lat: 26.5,
        lng: 31.7,
        etaMinutes: 5,
        distanceKm: 1.5,
        requestStatus: RideRequestStatus.accepted,
      );
}

class _FakeBusRepository implements BusRepository {
  @override
  Future<List<Bus>> nearbyBuses() async => const [
    Bus(line: '1', route: 'Route', eta: '2 min', distance: '500 m', seats: 18),
  ];
}

class _FakeSavedPlacesRepository implements SavedPlacesRepository {
  final places = <SavedPlace>[];
  var _seq = 0;

  @override
  Future<List<SavedPlace>> fetchPlaces() async => List.unmodifiable(places);

  @override
  Future<SavedPlace> addPlace(String label, String address) async {
    final place = SavedPlace(id: 'p${++_seq}', label: label, address: address);
    places.add(place);
    return place;
  }

  @override
  Future<SavedPlace> updatePlace(SavedPlace place) async {
    final index = places.indexWhere((p) => p.id == place.id);
    places[index] = place;
    return place;
  }

  @override
  Future<void> deletePlace(String id) async =>
      places.removeWhere((p) => p.id == id);
}

void main() {
  test('RequestBus creates a request for the selected line', () async {
    final repository = _FakeTripRepository();

    expect(await RequestBus(repository)(const BusRequest(line: 'R1', destination: 'x')), 'request-1');
    expect(repository.requestedLine, 'R1');
  });

  test('WatchRequestStatus carries the trip a driver accepted onto', () async {
    final repository = _FakeTripRepository()..tripId = 'trip-9';
    final snapshot = await WatchRequestStatus(repository)('request-1');
    expect(snapshot.id, 'request-1');
    expect(snapshot.tripId, 'trip-9');
    expect(snapshot.status, RideRequestStatus.pending);
    expect(snapshot.isOpen, isTrue);
  });

  test('CancelRequest reaches the repository with the request id', () async {
    final repository = _FakeTripRepository();
    await CancelRequest(repository)('request-1');
    expect(repository.cancelledId, 'request-1');
  });

  test('WatchRide maps the live trip the passenger is on', () async {
    final ride = await WatchRide(_FakeTripRepository())('trip-9');
    expect(ride.driverName, 'أحمد محمد علي');
    expect(ride.plate, 'أ ب ج 1234');
    expect(ride.routeCode, 'R1');
    expect(ride.hasPosition, isTrue);
    expect(ride.etaMinutes, 5);
    expect(ride.requestStatus, RideRequestStatus.accepted);
  });

  test('RequestBus rejects a blank line before reaching the data layer', () async {
    final repository = _FakeTripRepository();

    await expectLater(
      () => RequestBus(repository)(const BusRequest(line: '   ', destination: 'x')),
      throwsA(isA<ArgumentError>()),
    );
    expect(repository.requestedLine, isNull);
  });

  test('SavedPlacesController delegates mutations through use cases', () async {
    final repository = _FakeSavedPlacesRepository();
    final controller = SavedPlacesController(
      getSavedPlaces: GetSavedPlaces(repository),
      addSavedPlace: AddSavedPlace(repository),
      updateSavedPlace: UpdateSavedPlace(repository),
      deleteSavedPlace: DeleteSavedPlace(repository),
    );

    await controller.add('Home', 'A');
    await controller.load();
    expect(controller.places.single.label, 'Home');

    await controller.update(
      repository.places.single.copyWith(label: 'Work', address: 'B'),
    );
    expect(repository.places.single.label, 'Work');
    await controller.delete(repository.places.single.id!);
    expect(repository.places, isEmpty);
    controller.dispose();
  });

  test('GetNearbyBuses returns domain entities', () async {
    final result = await GetNearbyBuses(_FakeBusRepository())(const NoParams());

    expect(result, hasLength(1));
    expect(result.single.line, '1');
  });

  test(
    'AppSettingsController persists and restores settings through storage',
    () async {
      final storage = _FakeSettingsStorage();
      final controller = AppSettingsController(storage: storage);

      await controller.setTheme(ThemeMode.dark);
      await controller.setLocale(const Locale('en'));

      final restored = AppSettingsController(storage: storage);
      await restored.loadSavedSettings();

      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.locale.languageCode, 'en');
    },
  );
}
