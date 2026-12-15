import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/widgets/bus_map_view.dart';

/// The map with the buses that are actually on the road: it reads the active
/// trips from the API and refreshes them, instead of drawing sample markers.
class LiveBusMap extends StatefulWidget {
  const LiveBusMap({
    super.key,
    this.destination,
    this.userLocation,
    this.showRecenter = true,
    this.onRecenter,
    this.routeId,
    this.refresh = const Duration(seconds: 10),
  });

  final String? destination;
  final LatLng? userLocation;
  final bool showRecenter;
  final VoidCallback? onRecenter;
  final String? routeId;
  final Duration refresh;

  @override
  State<LiveBusMap> createState() => _LiveBusMapState();
}

class _LiveBusMapState extends State<LiveBusMap> {
  List<LatLng> _positions = const [];
  List<LatLng> _routePoints = const [];
  Timer? _timer;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(widget.refresh, (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final api = AppDependencies.apiClient;
      final query = widget.routeId == null ? null : {'route_id': widget.routeId!};
      final trips = await api.get('/passenger/trips', query: query);
      final items = (trips['items'] as List<dynamic>? ?? const []);
      final positions = <LatLng>[];
      String? routeId;
      for (final raw in items) {
        final trip = raw as Map<String, dynamic>;
        final location = trip['location'] as Map<String, dynamic>?;
        if (location == null) continue;
        final lat = _double(location['lat']);
        final lng = _double(location['lng']);
        if (lat == null || lng == null) continue;
        positions.add(LatLng(lat, lng));
        routeId ??= (trip['route'] as Map<String, dynamic>?)?['id'] as String?;
      }
      final points = routeId == null ? <LatLng>[] : await _loadRoutePoints(api, routeId);
      if (!mounted) return;
      setState(() {
        _positions = positions;
        _routePoints = points;
        _loading = false;
      });
    } on ApiException {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<List<LatLng>> _loadRoutePoints(ApiClient api, String routeId) async {
    final routes = await api.get('/routes');
    final items = (routes['items'] as List<dynamic>? ?? const []);
    for (final raw in items) {
      final route = raw as Map<String, dynamic>;
      if (route['id'] != routeId) continue;
      final stations = (route['stations'] as List<dynamic>? ?? const []);
      final points = <LatLng>[];
      for (final station in stations) {
        final row = station as Map<String, dynamic>;
        final lat = _double(row['lat']);
        final lng = _double(row['lng']);
        if (lat != null && lng != null) points.add(LatLng(lat, lng));
      }
      return points;
    }
    return const [];
  }

  double? _double(Object? value) => switch (value) {
        final num n => n.toDouble(),
        final String s => double.tryParse(s),
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    if (_loading && _positions.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return BusMapView(
      busPositions: _positions,
      routePoints: _routePoints,
      destination: widget.destination,
      userLocation: widget.userLocation,
      showRecenter: widget.showRecenter,
      onRecenter: widget.onRecenter,
    );
  }
}
