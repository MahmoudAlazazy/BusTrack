import 'dart:math' as math;

import '../../domain/entities/bus.dart';
import '../../domain/repositories/bus_repository.dart';
import '../../../../core/network/api_client.dart';

/// Buses on the road, read from the API: every active trip with its driver,
/// its live position and its free seats.
class BusApiRepository implements BusRepository {
  BusApiRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<Bus>> nearbyBuses() async {
    final data = await _api.get('/passenger/trips');
    final trips = (data['items'] as List<dynamic>? ?? const []);
    final routes = await _routes();
    return trips.map((raw) {
      final trip = raw as Map<String, dynamic>;
      final route = (trip['route'] as Map<String, dynamic>?) ?? const {};
      final routeId = route['id'] as String?;
      final stations = routes[routeId] ?? const <Map<String, dynamic>>[];
      final location = trip['location'] as Map<String, dynamic>?;
      final station = stations.isEmpty ? null : stations.first;
      final distanceKm = _distanceKm(location, station);
      final driver = (trip['driver'] as Map<String, dynamic>?) ?? const {};
      final vehicle = (trip['vehicle'] as Map<String, dynamic>?) ?? const {};
      final stationNames = [
        for (final station in stations) (station['name'] as String?) ?? '',
      ];
      final currentId = trip['current_station_id'] as String?;
      var currentIndex = -1;
      for (var i = 0; i < stations.length; i++) {
        if (stations[i]['id'] == currentId) currentIndex = i;
      }
      final etaMinutes = (trip['eta_to_destination_minutes'] as num?)?.toInt();
      return Bus(
        line: (route['code'] as String?) ?? (route['name'] as String?) ?? '',
        route: (route['name'] as String?) ?? '',
        // The server's own ETA, never the old distance-over-a-fixed-speed guess.
        eta: etaMinutes == null ? '—' : '$etaMinutes دقيقة',
        distance: distanceKm == null ? '—' : '${distanceKm.toStringAsFixed(1)} كم',
        seats: (trip['seats_available'] as num?)?.toInt() ?? 0,
        // The payload calls it full_name; reading 'name' left the card empty
        // and the screen fell back to a placeholder.
        driverName: (driver['full_name'] as String?) ?? (driver['name'] as String?) ?? '',
        driverRating: (driver['rating'] as num?)?.toDouble(),
        direction: switch ((route['direction'] as String?) ?? '') {
          'outbound' => 'ذهاب',
          'inbound' => 'عودة',
          _ => '',
        },
        plate: (vehicle['plate_number'] as String?) ?? '',
        stations: stationNames,
        currentStationIndex: currentIndex,
      );
    }).toList(growable: false);
  }

  Future<Map<String, List<Map<String, dynamic>>>> _routes() async {
    try {
      final data = await _api.get('/routes');
      final items = (data['items'] as List<dynamic>? ?? const []);
      final map = <String, List<Map<String, dynamic>>>{};
      for (final raw in items) {
        final route = raw as Map<String, dynamic>;
        final stations = (route['stations'] as List<dynamic>? ?? const [])
            .cast<Map<String, dynamic>>();
        map[route['id'] as String] = stations;
      }
      return map;
    } catch (_) {
      return const {};
    }
  }

  double? _distanceKm(Map<String, dynamic>? from, Map<String, dynamic>? to) {
    if (from == null || to == null) return null;
    final lat1 = (from['lat'] as num?)?.toDouble();
    final lng1 = (from['lng'] as num?)?.toDouble();
    final lat2 = (to['lat'] as num?)?.toDouble();
    final lng2 = (to['lng'] as num?)?.toDouble();
    if (lat1 == null || lng1 == null || lat2 == null || lng2 == null) return null;
    const earthKm = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLng = (lng2 - lng1) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return earthRadiusKm(earthKm, a);
  }

  double earthRadiusKm(double earthKm, double a) =>
      double.parse((2 * earthKm * math.asin(math.sqrt(a))).toStringAsFixed(2));
}
