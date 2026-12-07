import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/localization/app_localizations.dart';
import '../../features/transport/domain/entities/bus.dart';

class BusMapView extends StatelessWidget {
  final List<Bus> buses;
  final VoidCallback? onRecenter;
  final String? destination;
  final LatLng? userLocation;
  final bool showRecenter;

  const BusMapView({
    super.key,
    this.buses = const [],
    this.onRecenter,
    this.destination,
    this.userLocation,
    this.showRecenter = true,
  });

  static const _cairo = LatLng(30.0444, 31.2357);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: userLocation ?? _cairo,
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
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: const [
                      LatLng(30.035, 31.220),
                      LatLng(30.047, 31.238),
                      LatLng(30.060, 31.250),
                    ],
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
    const positions = [
      LatLng(30.050, 31.218),
      LatLng(30.061, 31.244),
      LatLng(30.032, 31.252),
      LatLng(30.071, 31.229),
    ];
    final busMarkers = List.generate(buses.isEmpty ? 3 : buses.length, (i) {
      return Marker(
        point: positions[i % positions.length],
        width: 44,
        height: 44,
        child: const Icon(
          Icons.directions_bus,
          color: Color(0xFFFF6500),
          size: 38,
        ),
      );
    });
    if (userLocation == null) return busMarkers;
    return [
      ...busMarkers,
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
    ];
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
