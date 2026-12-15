import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:bustrcker/core/usecase/usecase.dart';
import 'package:bustrcker/features/trip/domain/entities/bus_request.dart';
import 'package:bustrcker/features/trip/domain/repositories/trip_repository.dart';
import 'package:bustrcker/features/trip/domain/usecases/request_bus.dart';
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
  RideRequestStatus status = RideRequestStatus.pending;

  @override
  Future<String?> requestBus(BusRequest request) async {
    requestedLine = request.line;
    return request.line.isEmpty ? null : 'request-1';
  }

  @override
  Future<RideRequestStatus> requestStatus(String requestId) async => status;
}

class _FakeBusRepository implements BusRepository {
  @override
  Future<List<Bus>> nearbyBuses() async => const [
    Bus(line: '1', route: 'Route', eta: '2 min', distance: '500 m', seats: 18),
  ];
}

class _FakeSavedPlacesRepository implements SavedPlacesRepository {
  final places = <SavedPlace>[];

  @override
  List<SavedPlace> getPlaces() => List.unmodifiable(places);

  @override
  void addPlace(SavedPlace place) => places.add(place);

  @override
  void updatePlace(int index, SavedPlace place) => places[index] = place;

  @override
  void deletePlace(int index) => places.removeAt(index);
}

void main() {
  test('RequestBus creates a request for the selected line', () async {
    final repository = _FakeTripRepository();

    expect(await RequestBus(repository)(const BusRequest(line: 'R1', destination: 'x')), 'request-1');
    expect(repository.requestedLine, 'R1');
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

    await controller.add(const SavedPlace(name: 'Home', address: 'A'));
    await controller.load();
    expect(controller.places.single.name, 'Home');

    await controller.update(0, const SavedPlace(name: 'Work', address: 'B'));
    expect(repository.places.single.name, 'Work');
    await controller.delete(0);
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
