// Renders the ride and request screens at phone size with the app's own theme
// and a real Arabic font, and writes the pixels to /tmp so the layout can be
// looked at instead of assumed.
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
import 'package:bustrcker/features/trip/domain/entities/bus_request.dart';
import 'package:bustrcker/features/trip/domain/entities/ride_tracking.dart';
import 'package:bustrcker/features/trip/domain/repositories/trip_repository.dart';
import 'package:bustrcker/features/trip/domain/usecases/cancel_request.dart';
import 'package:bustrcker/features/trip/domain/usecases/request_bus.dart';
import 'package:bustrcker/features/trip/domain/usecases/watch_request_status.dart';
import 'package:bustrcker/features/trip/domain/usecases/watch_ride.dart';
import 'package:bustrcker/features/trip/presentation/ride_controller.dart';
import 'package:bustrcker/features/trip/presentation/ride_page.dart';
import 'package:bustrcker/features/trip/presentation/trip_flow_pages.dart';
import 'package:bustrcker/features/trip/presentation/trip_request_controller.dart';

class _FakeTripRepository implements TripRepository {
  _FakeTripRepository({this.accepted = true});

  final bool accepted;

  @override
  Future<String?> requestBus(BusRequest request) async => 'request-1';

  @override
  Future<RideRequestSnapshot> requestStatus(String requestId) async =>
      RideRequestSnapshot(id: requestId, status: RideRequestStatus.pending);

  @override
  Future<void> cancelRequest(String requestId) async {}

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
        locationStale: accepted,
        lat: 26.5591,
        lng: 31.6948,
        etaMinutes: 5,
        distanceKm: 1.5,
        requestStatus:
            accepted ? RideRequestStatus.accepted : RideRequestStatus.pending,
      );
}

const _shotKey = Key('shot');

Widget _wrap(Widget child, {Brightness brightness = Brightness.light}) =>
    MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: brightness == Brightness.light ? ThemeMode.light : ThemeMode.dark,
      home: RepaintBoundary(key: _shotKey, child: child),
    );

const _latinFamily = 'Roboto';
const _arabicFamily = 'NotoSansArabic';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  var loaded = false;
  for (final path in paths) {
    final file = File(path);
    if (!file.existsSync()) continue;
    final bytes = Uint8List.fromList(file.readAsBytesSync());
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    loaded = true;
  }
  if (loaded) await loader.load();
}

Future<void> _loadFonts() async {
  // A phone draws Latin with Roboto and Arabic with the system Arabic font;
  // the harness loads both so the render matches what a device shows.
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
}

ThemeData _theme(Brightness brightness) {
  final base = BusTrackApp.buildTheme(brightness);
  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: _latinFamily,
      fontFamilyFallback: const [_arabicFamily],
    ),
    primaryTextTheme: base.primaryTextTheme.apply(
      fontFamily: _latinFamily,
      fontFamilyFallback: const [_arabicFamily],
    ),
  );
}

Future<void> _capture(WidgetTester tester, String path) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_shotKey));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
    // The map asks for a cache directory; tests have no plugin for it.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => '/tmp',
        );
  });

  testWidgets('ride screen, light', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final repository = _FakeTripRepository();
    final controller = RideController(
      WatchRide(repository),
      CancelRequest(repository),
      tripId: 'trip-1',
      requestId: 'request-1',
    );

    await tester.pumpWidget(
      _wrap(RidePage(tripId: 'trip-1', requestId: 'request-1', controller: controller)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('أحمد محمد علي'), findsOneWidget);
    expect(find.textContaining('أ ب ج 1234'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, '/tmp/ride_light.png');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('ride screen, dark', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final repository = _FakeTripRepository();
    final controller = RideController(
      WatchRide(repository),
      CancelRequest(repository),
      tripId: 'trip-1',
      requestId: 'request-1',
    );

    await tester.pumpWidget(
      _wrap(
        RidePage(tripId: 'trip-1', requestId: 'request-1', controller: controller),
        brightness: Brightness.dark,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('أحمد محمد علي'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, '/tmp/ride_dark.png');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('request screen while waiting for a driver', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final repository = _FakeTripRepository(accepted: false);
    final controller = TripRequestController(
      RequestBus(repository),
      WatchRequestStatus(repository),
      CancelRequest(repository),
    );

    await tester.pumpWidget(
      _wrap(
        RequestConfirmationPage(
          line: 'R1',
          destination: 'خط الجامعة',
          controller: controller,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('خط الجامعة'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, '/tmp/request_waiting.png');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
