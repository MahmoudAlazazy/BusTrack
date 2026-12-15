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

  static const _routeOrange = Color(0xFFFF6500);

  /// The route as one clean orange line over the roads, with rounded bends.
  List<Widget> _progressLayers(List<LatLng> points) {
    return [
      PolylineLayer(
        polylines: [
          Polyline(
            points: points,
            color: _routeOrange,
            strokeWidth: 7,
            strokeCap: StrokeCap.round,
            strokeJoin: StrokeJoin.round,
            borderStrokeWidth: 1.5,
            borderColor: const Color(0xFFE05500),
          ),
        ],
      ),
    ];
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
      final first = LatLng(stops.first.lat, stops.first.lng);
      final last = LatLng(stops.last.lat, stops.last.lng);
      markers
        ..add(_stopLabel(first, stops.first.name, toRight: true))
        ..add(_stopLabel(last, stops.last.name, toRight: false))
        ..add(_startMarker(first))
        ..add(_endMarker(last));
    }

    for (final position in widget.busPositions) {
      markers.add(_busMarker(position));
    }
    final bus = _bus;
    if (bus != null && !widget.busPositions.contains(bus)) {
      markers.add(_busMarker(bus, heading: widget.busHeading));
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

  /// A white pill beside a stop, offset so it never sits on the line. The
  /// offset is in degrees rather than Alignment, because Alignment flips with
  /// the page direction and the pill would jump to the wrong side.
  Marker _stopLabel(LatLng point, String name, {required bool toRight}) {
    if (name.isEmpty) {
      return Marker(point: point, width: 0, height: 0, child: const SizedBox.shrink());
    }
    const latOffset = 0.0011;
    const lngOffset = 0.0011;
    final anchor = LatLng(
      point.latitude + (toRight ? latOffset : -latOffset),
      point.longitude + (toRight ? lngOffset : -lngOffset),
    );
    return Marker(
      point: anchor,
      width: 132,
      height: 24,
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: .16), blurRadius: 5),
          ],
        ),
        child: Text(
          name,
          maxLines: 1,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF232935),
          ),
        ),
      ),
    );
  }

  /// The bus: his own photograph of the bus, turned to its heading, with a soft
  /// glow behind it so it stays visible on a light basemap.
  Marker _busMarker(LatLng position, {double? heading}) => Marker(
    point: position,
    width: 68,
    height: 68,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                const Color(0xFFFF6500).withValues(alpha: .34),
                const Color(0xFFFF6500).withValues(alpha: 0),
              ],
            ),
          ),
        ),
        // The image points up, which is 0 degrees, the same as a heading of 0.
        Transform.rotate(
          angle: (heading ?? 0) * math.pi / 180,
          child: Image.asset(
            'assets/bus_marker.png',
            width: 56,
            height: 56,
            filterQuality: FilterQuality.medium,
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
        color: const Color(0xFF111827),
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
    child: const Icon(Icons.place_rounded, color: Color(0xFFE5342A), size: 30),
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
