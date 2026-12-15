import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/localization/app_localizations.dart';
import '../../features/transport/domain/entities/bus.dart';
import '../../features/trip/domain/entities/route_line.dart';

class BusMapView extends StatefulWidget {
  final List<Bus> buses;
  final List<LatLng> busPositions;

  /// The line a single ride drives, with its stops. When set, the map draws the
  /// whole road, splits it at the bus, and frames it.
  final RouteLine? routeLine;

  /// The bus of the ride being watched, in real coordinates.
  final LatLng? busPosition;

  /// Which way the bus points, in degrees clockwise from north.
  final double? busHeading;
  final List<LatLng> routePoints;
  final VoidCallback? onRecenter;
  final String? destination;
  final LatLng? userLocation;
  final bool showRecenter;

  const BusMapView({
    super.key,
    this.buses = const [],
    this.busPositions = const [],
    this.routeLine,
    this.busPosition,
    this.busHeading,
    this.routePoints = const [],
    this.onRecenter,
    this.destination,
    this.userLocation,
    this.showRecenter = true,
  });

  static const _fallbackCenter = LatLng(26.5591, 31.6948);

  @override
  State<BusMapView> createState() => _BusMapViewState();
}

class _BusMapViewState extends State<BusMapView> {
  final MapController _map = MapController();
  bool _framed = false;

  List<LatLng> get _shape => [
        for (final point in widget.routeLine?.shape ?? const <RoutePoint>[])
          LatLng(point.lat, point.lng),
      ];

  List<LatLng> get _routePoints =>
      _shape.isNotEmpty ? _shape : widget.routePoints;

  LatLng? get _bus => widget.busPosition;

  @override
  void didUpdateWidget(covariant BusMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bus = _bus;
    if (bus != null && bus != oldWidget.busPosition && _framed) {
      _map.move(bus, _map.camera.zoom);
    }
  }

  /// The zoom that makes the whole route fill the frame, worked out from the
  /// bounds and the space the map actually has, so it never lands half-framed.
  double _fitZoom(List<LatLng> points, Size size) {
    if (points.length < 2 || size.width <= 0 || size.height <= 0) return 13.5;
    var minLat = points.first.latitude, maxLat = points.first.latitude;
    var minLng = points.first.longitude, maxLng = points.first.longitude;
    for (final point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }
    const metersPerDegreeLat = 111320.0;
    final latRadians = (minLat + maxLat) / 2 * math.pi / 180;
    final heightMeters = (maxLat - minLat) * metersPerDegreeLat;
    final widthMeters = (maxLng - minLng) * metersPerDegreeLat * math.cos(latRadians);
    final usableWidth = (size.width - 48).clamp(1.0, double.infinity);
    final usableHeight = (size.height - 128).clamp(1.0, double.infinity);
    final zoomX = _zoomFor(widthMeters, usableWidth);
    final zoomY = _zoomFor(heightMeters, usableHeight);
    return math.min(zoomX, zoomY).clamp(3.0, 17.5);
  }

  double _zoomFor(double meters, double pixels) {
    if (meters <= 1) return 17.5;
    return math.log(156543.03 * math.cos(26.56 * math.pi / 180) * pixels / meters) / math.ln2;
  }

  @override
  Widget build(BuildContext context) {
    final points = _routePoints;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          LayoutBuilder(
            builder: (context, constraints) => FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: points.length > 1
                  ? LatLng(
                      (points.first.latitude + points.last.latitude) / 2,
                      (points.first.longitude + points.last.longitude) / 2,
                    )
                  : widget.userLocation ??
                  (_bus ??
                      (widget.busPositions.isNotEmpty
                          ? widget.busPositions.first
                          : null)) ??
                  (points.isNotEmpty ? points.first : BusMapView._fallbackCenter),
              initialZoom: _fitZoom(points, Size(constraints.maxWidth, constraints.maxHeight)),
              onMapReady: () {
                _framed = true;
              },
              interactionOptions:
                  const InteractionOptions(flags: InteractiveFlag.all),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.bus.tracker',
              ),
              if (points.length > 1) ..._progressLayers(points),
              MarkerLayer(markers: _markers()),
            ],
            ),
          ),
          if (widget.destination != null)
            Positioned(
              top: 16,
              right: 78,
              child: _DestinationLabel(text: widget.destination!),
            ),
          if (widget.showRecenter)
            Positioned(
              bottom: 12,
              left: 14,
              child: InkWell(
                onTap: widget.onRecenter ?? () => _recenter(points),
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .18),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Text(
                        context.l10n.get('recenterMap'),
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      SizedBox(width: 5),
                      Icon(Icons.gps_fixed,
                          color: Color(0xFFFF6500), size: 18),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The road colours, sampled from the app's own splash: the ribbon is
  /// rgb(35,41,53) with rgb(255,225,80) dashes.
  static const _roadNavy = Color(0xFF232935);
  static const _roadDash = Color(0xFFFFE150);
  static const _brandOrange = Color(0xFFFF6500);
  static const _creamDash = Color(0xFFFFE9D2);

  /// The route as a road: a wide ribbon with round bends, a dashed centre line,
  /// and the part already driven in the brand orange.
  List<Widget> _progressLayers(List<LatLng> points) {
    final bus = _bus;
    final route = widget.routeLine;
    final behind = <LatLng>[];
    final ahead = <LatLng>[];
    if (route == null || bus == null) {
      ahead.addAll(points);
    } else {
      final (rawBehind, rawAhead) =
          route.splitAt(RoutePoint(bus.latitude, bus.longitude));
      behind.addAll([for (final p in rawBehind) LatLng(p.lat, p.lng)]);
      ahead.addAll([for (final p in rawAhead) LatLng(p.lat, p.lng)]);
    }
    return [
      // the road body, one ribbon per state, so a bend never breaks the shape
      PolylineLayer(
        polylines: [
          Polyline(
            points: points,
            color: _roadNavy,
            strokeWidth: 17,
            strokeCap: StrokeCap.round,
            strokeJoin: StrokeJoin.round,
          ),
        ],
      ),
      if (behind.length > 1)
        PolylineLayer(
          polylines: [
            Polyline(
              points: behind,
              color: _brandOrange,
              strokeWidth: 17,
              strokeCap: StrokeCap.round,
              strokeJoin: StrokeJoin.round,
            ),
          ],
        ),
      // the centre line, dashed, in the colour of whichever stretch it is on
      PolylineLayer(
        polylines: [
          for (final segment in _dashes(ahead))
            Polyline(
              points: segment,
              color: _roadDash,
              strokeWidth: 3,
              strokeCap: StrokeCap.round,
            ),
          for (final segment in _dashes(behind))
            Polyline(
              points: segment,
              color: _creamDash,
              strokeWidth: 3,
              strokeCap: StrokeCap.round,
            ),
        ],
      ),
    ];
  }

  /// Cuts a line into dashes of [dashMeters] with [gapMeters] between them.
  List<List<LatLng>> _dashes(
    List<LatLng> points, {
    double dashMeters = 16,
    double gapMeters = 14,
  }) {
    if (points.length < 2) return const [];
    const metersPerDegreeLat = 111320.0;
    final latScale = metersPerDegreeLat;
    final lngScale = metersPerDegreeLat * math.cos(points.first.latitude * math.pi / 180);
    double metersBetween(LatLng a, LatLng b) {
      final dy = (b.latitude - a.latitude) * latScale;
      final dx = (b.longitude - a.longitude) * lngScale;
      return math.sqrt(dx * dx + dy * dy);
    }

    final result = <List<LatLng>>[];
    var current = <LatLng>[points.first];
    var onDash = true;
    var left = dashMeters;
    for (var i = 1; i < points.length; i++) {
      var from = points[i - 1];
      final to = points[i];
      var segment = metersBetween(from, to);
      while (segment > 0) {
        if (segment < left) {
          if (onDash) current.add(to);
          left -= segment;
          segment = 0;
          break;
        }
        final ratio = left / segment;
        final cut = LatLng(
          from.latitude + (to.latitude - from.latitude) * ratio,
          from.longitude + (to.longitude - from.longitude) * ratio,
        );
        if (onDash) {
          current.add(cut);
          if (current.length > 1) result.add(current);
        }
        onDash = !onDash;
        left = onDash ? dashMeters : gapMeters;
        current = onDash ? <LatLng>[cut] : <LatLng>[];
        from = cut;
        segment = metersBetween(from, to);
      }
    }
    if (onDash && current.length > 1) result.add(current);
    return result;
  }

  List<Marker> _markers() {
    final markers = <Marker>[];
    final stops = widget.routeLine?.stops ?? const <RouteStop>[];
    final points = _routePoints;

    if (stops.isEmpty && points.length > 1) {
      markers
        ..add(_startMarker(points.first))
        ..add(_endMarker(points.last));
    }

    for (final stop in stops) {
      markers.add(
        Marker(
          point: LatLng(stop.lat, stop.lng),
          width: 14,
          height: 14,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: stop.passed ? const Color(0xFF98A2B3) : Colors.white,
              border: Border.all(
                color: stop.passed
                    ? const Color(0xFF98A2B3)
                    : const Color(0xFFFF6500),
                width: 2.5,
              ),
            ),
          ),
        ),
      );
    }
    if (stops.isNotEmpty) {
      markers
        ..add(_startMarker(LatLng(stops.first.lat, stops.first.lng)))
        ..add(_endMarker(LatLng(stops.last.lat, stops.last.lng)));
    }

    for (final position in widget.busPositions) {
      markers.add(_busMarker(position));
    }
    final bus = _bus;
    if (bus != null && !widget.busPositions.contains(bus)) {
      markers.add(_busMarker(bus));
    }
    if (widget.userLocation != null) {
      markers.add(
        Marker(
          point: widget.userLocation!,
          width: 26,
          height: 26,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2E90FA),
              border: Border.all(color: Colors.white, width: 2.5),
            ),
          ),
        ),
      );
    }
    return markers;
  }

  /// The bus: small, in a soft peach circle like the splash, pointing the way
  /// it drives.
  Marker _busMarker(LatLng position) => Marker(
    point: position,
    width: 38,
    height: 38,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFFFE6D5),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 5),
            ],
          ),
        ),
        Icon(Icons.directions_bus_rounded, color: const Color(0xFF232935), size: 19),
        Transform.rotate(
          angle: (widget.busHeading ?? 0) * math.pi / 180,
          child: const Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(Icons.navigation_rounded, color: Color(0xFFFF6500), size: 11),
            ),
          ),
        ),
      ],
    ),
  );

  /// Where the line starts: a small quiet dot.
  Marker _startMarker(LatLng point) => Marker(
    point: point,
    width: 18,
    height: 18,
    child: Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF232935),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 3),
        ],
      ),
    ),
  );

  /// Where it ends: a small pin.
  Marker _endMarker(LatLng point) => Marker(
    point: point,
    width: 22,
    height: 30,
    child: const Icon(Icons.place_rounded, color: Color(0xFF232935), size: 24),
  );

  void _frameRoute(List<LatLng> points) {
    if (points.length < 2) return;
    _framed = true;
    _map.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.fromLTRB(24, 84, 24, 44),
        maxZoom: 17,
      ),
    );
  }

  void _recenter(List<LatLng> points) {
    final bus = _bus;
    if (bus != null) {
      _map.move(bus, 16);
      return;
    }
    if (points.length > 1) {
      _frameRoute(points);
    }
  }
}

class _DestinationLabel extends StatelessWidget {
  final String text;
  const _DestinationLabel({required this.text});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: .18), blurRadius: 6),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
              const Icon(Icons.location_on,
                  color: Color(0xFFFF6500), size: 24),
            ],
          ),
        ),
      );
}
