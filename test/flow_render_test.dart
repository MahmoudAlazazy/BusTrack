// Renders the ride-request flow in the order a passenger meets it, from his
// screens with data behind them, one PNG per step.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bustrcker/core/localization/app_localizations.dart';
import 'package:bustrcker/features/app/presentation/app.dart';
import 'package:bustrcker/features/destination/presentation/destination_page.dart';
import 'package:bustrcker/features/transport/domain/entities/bus.dart';
import 'package:bustrcker/features/transport/presentation/bus_details_page.dart';
import 'package:bustrcker/features/trip/domain/entities/bus_request.dart';
import 'package:bustrcker/features/trip/domain/entities/ride_tracking.dart';
import 'package:bustrcker/features/trip/domain/repositories/trip_repository.dart';
import 'package:bustrcker/features/trip/domain/usecases/cancel_request.dart';
import 'package:bustrcker/features/trip/domain/usecases/rate_trip.dart';
import 'package:bustrcker/features/trip/domain/usecases/request_bus.dart';
import 'package:bustrcker/features/trip/domain/usecases/watch_request_status.dart';
import 'package:bustrcker/features/trip/domain/usecases/watch_ride.dart';
import 'package:bustrcker/features/trip/presentation/ride_controller.dart';
import 'package:bustrcker/features/trip/presentation/trip_completed_page.dart';
import 'package:bustrcker/features/trip/presentation/trip_flow_pages.dart';
import 'package:bustrcker/features/trip/presentation/trip_page.dart';
import 'package:bustrcker/features/trip/presentation/trip_rating_controller.dart';
import 'package:bustrcker/features/trip/domain/entities/route_line.dart';

import 'fixtures/route_r1.dart';
import 'package:bustrcker/features/trip/presentation/trip_request_controller.dart';
import 'package:bustrcker/features/trip/domain/usecases/load_completed_ride.dart';
import 'package:bustrcker/features/history/domain/entities/ride_history_item.dart';
import 'package:bustrcker/features/history/domain/repositories/ride_history_repository.dart';

class _FakeTrips implements TripRepository {
  /// Where the bus sits on the line, 0 at the first point and 1 at the last.
  double busFraction = 0.15;

  List<double> get _busPoint => r1Shape[(busFraction * (r1Shape.length - 1)).round()];

  RouteLine get _line => RouteLine(
    shape: [for (final p in r1Shape) RoutePoint(p[0], p[1])],
    stops: [
      for (var i = 0; i < r1Stops.length; i++)
        RouteStop(
          name: r1Stops[i][0] as String,
          lat: r1Stops[i][1] as double,
          lng: r1Stops[i][2] as double,
          passed: i <= (busFraction * (r1Stops.length - 1)).floor(),
        ),
    ],
  );

  _FakeTrips({this.accepted = false, this.status = 'scheduled'});

  final bool accepted;
  final String status;

  @override
  Future<String?> requestBus(BusRequest request) async => 'request-1';

  @override
  Future<RideRequestSnapshot> requestStatus(String requestId) async =>
      RideRequestSnapshot(id: requestId, status: RideRequestStatus.pending);

  @override
  Future<void> cancelRequest(String requestId) async {}

  @override
  Future<void> rateTrip(String tripId, int stars, {String? comment}) async {}

  @override
  Future<RideTracking> trackRide(String tripId) async => RideTracking(
        tripId: tripId,
        status: status,
        routeId: 'route-1',
        routeName: 'خط الجامعة',
        routeCode: 'R1',
        driverName: 'أحمد محمد علي',
        driverPhone: '01000000001',
        driverId: 'driver-1',
        plate: 'أ ب ج 1234',
        model: 'تويوتا كوستر',
        locationStale: false,
        lat: _busPoint[0],
        lng: _busPoint[1],
        heading: busFraction < 0.5 ? 135 : 20,
        routeLine: _line,
        etaMinutes: 5,
        distanceKm: 1.5,
        currentStationName: 'جامعة القاهرة',
        stopsRemaining: 2,
        fare: 25,
        driverRating: 4.8,
        requestStatus:
            accepted ? RideRequestStatus.accepted : RideRequestStatus.pending,
      );
}

const _shotKey = Key('shot');
const _latinFamily = 'Roboto';
const _arabicFamily = 'NotoSansArabic';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  var loaded = false;
  for (final path in paths) {
    final file = File(path);
    if (!file.existsSync()) continue;
    loader.addFont(Future.value(ByteData.view(Uint8List.fromList(file.readAsBytesSync()).buffer)));
    loaded = true;
  }
  if (loaded) await loader.load();
}

ThemeData _theme(Brightness brightness) {
  final base = BusTrackApp.buildTheme(brightness);
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: _latinFamily, fontFamilyFallback: const [_arabicFamily]),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: _latinFamily, fontFamilyFallback: const [_arabicFamily]),
  );
}

Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: _theme(Brightness.light),
  home: Directionality(textDirection: TextDirection.rtl, child: RepaintBoundary(key: _shotKey, child: child)),
);

Future<void> _capture(WidgetTester tester, String path) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_shotKey));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}


class _FakeHistory implements RideHistoryRepository {
  @override
  Future<List<RideHistoryItem>> pastRides() async => const [];
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFont(_latinFamily, const [
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/Roboto-Bold.ttf',
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/Roboto-Medium.ttf',
    ]);
    await _loadFont(_arabicFamily, const [
      '/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf',
      '/usr/share/fonts/truetype/noto/NotoSansArabic-Bold.ttf',
    ]);
    await _loadFont('MaterialIcons', const [
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '/tmp',
    );
  });

  Future<void> render(WidgetTester tester, Widget page, String path) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(page));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _capture(tester, path);
    await tester.pumpWidget(const SizedBox.shrink());
  }

  testWidgets('1 home with buses', (tester) async {
    await render(tester, const DestinationPage(), '/tmp/flow_1_home.png');
  });

  testWidgets('2 bus details', (tester) async {
    await render(
      tester,
      const BusDetailsPage(
        bus: Bus(line: 'R1', route: 'خط الجامعة', eta: '5 دقايق', distance: '1.5 كم', seats: 4),
      ),
      '/tmp/flow_2_bus_details.png',
    );
  });

  testWidgets('3 request confirmation', (tester) async {
    final repository = _FakeTrips();
    final controller = TripRequestController(
      RequestBus(repository),
      WatchRequestStatus(repository),
      CancelRequest(repository),
    );
    await render(
      tester,
      RequestConfirmationPage(line: 'R1', destination: 'خط الجامعة', controller: controller),
      '/tmp/flow_3_request.png',
    );
  });

  testWidgets('4 waiting for the driver', (tester) async {
    final repository = _FakeTrips(accepted: true);
    final controller = RideController(
      WatchRide(repository),
      CancelRequest(repository),
      LoadCompletedRide(_FakeHistory()),
      tripId: 'trip-1',
      requestId: 'request-1',
    );
    await render(tester, BusOnRoutePage(controller: controller), '/tmp/flow_4_waiting.png');
  });

  testWidgets('5 the ride', (tester) async {
    final repository = _FakeTrips(accepted: true, status: 'active');
    final controller = RideController(
      WatchRide(repository),
      CancelRequest(repository),
      LoadCompletedRide(_FakeHistory()),
      tripId: 'trip-1',
      requestId: 'request-1',
    );
    addTearDown(controller.dispose);
    await render(tester, TripPage(controller: controller), '/tmp/flow_5_ride.png');
  });

  testWidgets('6 completed', (tester) async {
    final repository = _FakeTrips(accepted: true, status: 'completed');
    final rating = TripRatingController(
      rateTrip: RateTrip(repository),
      tripId: 'trip-1',
    );
    addTearDown(rating.dispose);
    final ride = await repository.trackRide('trip-1');
    await render(
      tester,
      TripCompletedPage(controller: rating, ride: ride),
      '/tmp/flow_6_completed.png',
    );
  });

  testWidgets('7 the route line with the bus early on', (tester) async {
    final repository = _FakeTrips(accepted: true, status: 'active')..busFraction = 0.15;
    final controller = RideController(
      WatchRide(repository),
      CancelRequest(repository),
      LoadCompletedRide(_FakeHistory()),
      tripId: 'trip-1',
      requestId: 'request-1',
    );
    addTearDown(controller.dispose);
    await render(tester, TripPage(controller: controller), '/tmp/route_a.png');
  });

  testWidgets('8 the same trip, bus further along', (tester) async {
    final repository = _FakeTrips(accepted: true, status: 'active')..busFraction = 0.78;
    final controller = RideController(
      WatchRide(repository),
      CancelRequest(repository),
      LoadCompletedRide(_FakeHistory()),
      tripId: 'trip-1',
      requestId: 'request-1',
    );
    addTearDown(controller.dispose);
    await render(tester, TripPage(controller: controller), '/tmp/route_b.png');
  });
}
