// Renders the passenger screens a person meets in the first five minutes from
// payloads captured off the live API, so the real field names and shapes are
// exercised and the pixels can be looked at.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:bustrcker/core/localization/app_localizations.dart';
import 'package:bustrcker/core/network/api_client.dart';
import 'package:bustrcker/features/destination/presentation/destination_page.dart';
import 'package:bustrcker/features/home/presentation/home_page.dart';
import 'package:bustrcker/features/saved_places/data/repositories/saved_places_repository_impl.dart';
import 'package:bustrcker/features/saved_places/domain/usecases/add_saved_place.dart';
import 'package:bustrcker/features/saved_places/domain/usecases/delete_saved_place.dart';
import 'package:bustrcker/features/saved_places/domain/usecases/get_saved_places.dart';
import 'package:bustrcker/features/saved_places/domain/usecases/update_saved_place.dart';
import 'package:bustrcker/features/saved_places/presentation/saved_places_controller.dart';
import 'package:bustrcker/features/transport/data/repositories/bus_api_repository.dart';
import 'package:bustrcker/features/transport/domain/usecases/get_nearby_buses.dart';
import 'package:bustrcker/features/transport/presentation/bus_controller.dart';
import 'package:bustrcker/features/transport/presentation/bus_details_page.dart';
import 'package:bustrcker/features/auth/presentation/login_page.dart';
import 'package:bustrcker/features/trip/domain/usecases/rate_trip.dart';
import 'package:bustrcker/features/trip/presentation/trip_completed_page.dart';
import 'package:bustrcker/features/trip/presentation/trip_rating_controller.dart';
import 'package:bustrcker/features/trip/data/repositories/trip_api_repository.dart';
import 'package:bustrcker/features/trip/presentation/trip_flow_pages.dart';
import 'package:bustrcker/features/trip/domain/usecases/cancel_request.dart';
import 'package:bustrcker/features/trip/domain/usecases/request_bus.dart';
import 'package:bustrcker/features/trip/domain/usecases/watch_request_status.dart';
import 'package:bustrcker/features/trip/presentation/trip_request_controller.dart';

const _shotKey = Key('shot');

/// Serves the payloads captured from the live API, so the real parsing path
/// runs without a network.
class _LivePayloads extends http.BaseClient {
  _LivePayloads(this.files);
  final Map<String, String> files;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    for (final entry in files.entries) {
      if (path.contains(entry.key)) {
        final bytes = File(entry.value).readAsBytesSync();
        return http.StreamedResponse(
          Stream.value(bytes),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
    }
    return http.StreamedResponse(Stream.value(Uint8List(0)), 404);
  }
}

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  var loaded = false;
  for (final path in paths) {
    final file = File(path);
    if (!file.existsSync()) continue;
    loader.addFont(
      Future.value(ByteData.view(Uint8List.fromList(file.readAsBytesSync()).buffer)),
    );
    loaded = true;
  }
  if (loaded) await loader.load();
}

Widget _wrap(Widget child) {
  final base = ThemeData.light(useMaterial3: true);
  return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: base.copyWith(
        textTheme: base.textTheme.apply(
          fontFamily: 'Roboto',
          fontFamilyFallback: const ['NotoSansArabic'],
        ),
      ),
      home: RepaintBoundary(key: _shotKey, child: child),
    );
}

Future<void> _shoot(WidgetTester tester, String path) async {
  // Encoding the frame needs real async work, which the test's fake clock
  // would otherwise never let finish.
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_shotKey),
    );
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFont('Roboto', const [
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/Roboto-Bold.ttf',
    ]);
    await _loadFont('NotoSansArabic', const [
      '/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf',
      '/usr/share/fonts/truetype/noto/NotoSansArabic-Bold.ttf',
    ]);
    await _loadFont('MaterialIcons', const [
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => '/tmp',
        );
  });

  testWidgets('home map renders the live buses', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final api = ApiClient(
      httpClient: _LivePayloads({'/passenger/trips': '/tmp/live/buses.json'}),
      baseUrl: 'https://live.test/api/v1',
    );
    final controller = BusController(GetNearbyBuses(BusApiRepository(api)));

    await tester.pumpWidget(_wrap(DestinationPage(controller: controller)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    await _shoot(tester, '/tmp/screen_home_map.png');
  });

  testWidgets('search results filter the live buses', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final api = ApiClient(
      httpClient: _LivePayloads({'/passenger/trips': '/tmp/live/buses.json'}),
      baseUrl: 'https://live.test/api/v1',
    );
    final controller = BusController(GetNearbyBuses(BusApiRepository(api)));

    await tester.pumpWidget(_wrap(DestinationPage(controller: controller)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));

    final field = find.byType(TextField).first;
    await tester.enterText(field, 'الجامعة');
    await tester.pump(const Duration(milliseconds: 400));
    await _shoot(tester, '/tmp/screen_search_results.png');
  });

  testWidgets('saved places renders the live places', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final api = ApiClient(
      httpClient: _LivePayloads({'/passenger/places': '/tmp/live/places.json'}),
      baseUrl: 'https://live.test/api/v1',
    );
    final repository = SavedPlacesRepositoryImpl(api);
    final controller = SavedPlacesController(
      getSavedPlaces: GetSavedPlaces(repository),
      addSavedPlace: AddSavedPlace(repository),
      updateSavedPlace: UpdateSavedPlace(repository),
      deleteSavedPlace: DeleteSavedPlace(repository),
    );

    await tester.pumpWidget(_wrap(SavedPlacesPage(controller: controller)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    await _shoot(tester, '/tmp/screen_saved_places.png');
  });

  testWidgets('bus details renders the live bus', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final api = ApiClient(
      httpClient: _LivePayloads({
        '/passenger/trips': '/tmp/live/buses.json',
        '/routes': '/tmp/live/routes.json',
      }),
      baseUrl: 'https://live.test/api/v1',
    );
    final controller = BusController(GetNearbyBuses(BusApiRepository(api)));
    await controller.load();
    expect(controller.buses, isNotEmpty, reason: 'the live payload carries a bus');

    await tester.pumpWidget(_wrap(BusDetailsPage(bus: controller.buses.first)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    await _shoot(tester, '/tmp/screen_bus_details.png');
  });

  testWidgets('the end-of-ride screen and its rating stars render', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final api = ApiClient(
      // A trip this harness completed on a demo vehicle through the API, so the
      // fare, the duration and the distance are the server's own numbers.
      httpClient: _LivePayloads({'/track': '/tmp/live/completed_track.json'}),
      baseUrl: 'https://live.test/api/v1',
    );
    final repository = TripApiRepository(api);
    final ride = await repository.trackRide('01b130b4-7310-4641-a0ad-6839c24b4517');
    final controller = TripRatingController(
      rateTrip: RateTrip(repository),
      tripId: ride.tripId,
    );

    await tester.pumpWidget(
      _wrap(TripCompletedPage(controller: controller, ride: ride)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    // Five stars tapped, so the filled state is what gets looked at.
    final stars = find.byIcon(Icons.star);
    if (stars.evaluate().isNotEmpty) {
      await tester.tap(stars.at(4));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await _shoot(tester, '/tmp/screen_trip_completed.png');
  });

  testWidgets('the sign-in screen paints', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const LoginPage()));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    await _shoot(tester, '/tmp/screen_login.png');
  });

  testWidgets('the request confirmation shows the live line', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final api = ApiClient(
      httpClient: _LivePayloads({'/routes': '/tmp/live/routes.json'}),
      baseUrl: 'https://live.test/api/v1',
    );
    final tripRepository = TripApiRepository(api);
    final controller = TripRequestController(
      RequestBus(tripRepository),
      WatchRequestStatus(tripRepository),
      CancelRequest(tripRepository),
    );

    await tester.pumpWidget(
      _wrap(
        RequestConfirmationPage(
          line: 'خط الجامعة',
          destination: 'مدينة نصر',
          controller: controller,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    await _shoot(tester, '/tmp/screen_request_confirmation.png');
  });
}
