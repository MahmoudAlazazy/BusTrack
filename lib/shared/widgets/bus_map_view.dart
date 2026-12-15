import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/localization/app_localizations.dart';
import '../../features/transport/domain/entities/bus.dart';

class BusMapView extends StatelessWidget {
  final List<Bus> buses;

  /// Where the buses actually are, from the API. Empty means nothing to draw:
  /// the map never invents a position.
  final List<LatLng> busPositions;
  final List<LatLng> routePoints;
  final VoidCallback? onRecenter;
  final String? destination;
  final LatLng? userLocation;
  final bool showRecenter;

  const BusMapView({
    super.key,
    this.buses = const [],
    this.busPositions = const [],
    this.routePoints = const [],
    this.onRecenter,
    this.destination,
    this.userLocation,
    this.showRecenter = true,
  });

  /// Only used when there is nothing to show yet, so the map has a centre.
  static const _fallbackCenter = LatLng(26.5591, 31.6948);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: userLocation ??
                  (busPositions.isNotEmpty ? busPositions.first : null) ??
                  (routePoints.isNotEmpty ? routePoints.first : _fallbackCenter),
              initialZoom: 13.5,
              interactionOptions: InteractionOptions(
                flags: InteractiveFlag.all,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.bus.tracker',
              ),
              if (routePoints.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      color: const Color(0xFFFF6500),
                      strokeWidth: 5,
                    ),
                  ],
                ),
              MarkerLayer(markers: _markers()),
            ],
          ),
          if (destination != null)
            Positioned(
              top: 16,
              right: 78,
              child: _DestinationLabel(text: destination!),
            ),
          if (showRecenter)
            Positioned(
              bottom: 12,
              left: 14,
              child: InkWell(
                onTap: onRecenter,
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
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
                      Icon(Icons.gps_fixed, color: Color(0xFFFF6500), size: 18),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Marker> _markers() {
    final markers = <Marker>[
      for (final position in busPositions)
        Marker(
          point: position,
          width: 44,
          height: 44,
          child: const Icon(
            Icons.directions_bus,
            color: Color(0xFFFF6500),
            size: 38,
          ),
        ),
    ];
    if (userLocation != null) {
      markers.add(
        Marker(
          point: userLocation!,
          width: 48,
          height: 48,
          child: const Icon(
            Icons.my_location,
            color: Color(0xFFFF6500),
            size: 38,
          ),
        ),
      );
    }
    return markers;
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
        BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 6),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
          const Icon(Icons.location_on, color: Color(0xFFFF6500), size: 24),
        ],
      ),
    ),
  );
}
