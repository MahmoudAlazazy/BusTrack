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

  @override
  Widget build(BuildContext context) {
    final points = _routePoints;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: widget.userLocation ??
                  (_bus ??
                      (widget.busPositions.isNotEmpty
                          ? widget.busPositions.first
                          : null)) ??
                  (points.isNotEmpty ? points.first : BusMapView._fallbackCenter),
              initialZoom: 13.5,
              onMapReady: () {
                if (points.length > 1) {
                  _frameRoute(points);
                } else {
                  _framed = true;
                }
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

  /// The line as two polylines: what the bus has driven, and what is left.
  List<Widget> _progressLayers(List<LatLng> points) {
    final bus = _bus;
    final route = widget.routeLine;
    if (route == null || bus == null) {
      return [
        PolylineLayer(
          polylines: [
            Polyline(
                points: points,
                color: const Color(0xFFFF6500),
                strokeWidth: 5),
          ],
        ),
      ];
    }
    final (behind, ahead) =
        route.splitAt(RoutePoint(bus.latitude, bus.longitude));
    return [
      PolylineLayer(
        polylines: [
          Polyline(
              points: points, color: const Color(0xFFB9C0CC), strokeWidth: 6),
        ],
      ),
      if (behind.length > 1)
        PolylineLayer(
          polylines: [
            Polyline(
              points: [for (final p in behind) LatLng(p.lat, p.lng)],
              color: const Color(0xFFFF6500),
              strokeWidth: 6,
            ),
          ],
        ),
      if (ahead.length > 1)
        PolylineLayer(
          polylines: [
            Polyline(
              points: [for (final p in ahead) LatLng(p.lat, p.lng)],
              color: const Color(0xFFFFB27A),
              strokeWidth: 5,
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
        ..add(_endpointMarker(
            points.first, const Color(0xFF16A34A), Icons.play_arrow_rounded))
        ..add(_endpointMarker(
            points.last, const Color(0xFF111827), Icons.flag_rounded));
    }

    for (final stop in stops) {
      markers.add(
        Marker(
          point: LatLng(stop.lat, stop.lng),
          width: 18,
          height: 18,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: stop.passed ? const Color(0xFFB9C0CC) : Colors.white,
              border: Border.all(
                color: stop.passed
                    ? const Color(0xFFB9C0CC)
                    : const Color(0xFFFF6500),
                width: 3,
              ),
            ),
          ),
        ),
      );
    }
    if (stops.isNotEmpty) {
      markers
        ..add(_endpointMarker(LatLng(stops.first.lat, stops.first.lng),
            const Color(0xFF16A34A), Icons.play_arrow_rounded))
        ..add(_endpointMarker(LatLng(stops.last.lat, stops.last.lng),
            const Color(0xFF111827), Icons.flag_rounded));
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
          width: 48,
          height: 48,
          child: const Icon(Icons.my_location,
              color: Color(0xFFFF6500), size: 38),
        ),
      );
    }
    return markers;
  }

  Marker _busMarker(LatLng position) => Marker(
        point: position,
        width: 44,
        height: 44,
        child: const Icon(Icons.directions_bus,
            color: Color(0xFFFF6500), size: 38),
      );

  Marker _endpointMarker(LatLng point, Color color, IconData icon) => Marker(
        point: point,
        width: 30,
        height: 30,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: .22), blurRadius: 5),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      );

  void _frameRoute(List<LatLng> points) {
    _framed = true;
    _map.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.all(40),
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
