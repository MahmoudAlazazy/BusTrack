import '../../domain/entities/bus_request.dart';
import '../../domain/repositories/trip_repository.dart';
import '../../../../core/network/api_client.dart';

/// Requesting a bus is a real ride request on the API: it picks the route the
/// passenger chose, takes the first station on it as the pickup, and leaves the
/// 45-second accept window to the server.
class TripApiRepository implements TripRepository {
  TripApiRepository(this._api);

  final ApiClient _api;

  @override
  Future<bool> requestBus(BusRequest request) async {
    final route = await _routeFor(request.line);
    final stationId = route?['station_id'] as String?;
    final body = <String, dynamic>{'passengers_count': 1};
    if (stationId != null) body['pickup_station_id'] = stationId;

    final created = await _api.post('/passenger/requests', body: body);
    final rideRequest = created['request'] as Map<String, dynamic>?;
    return rideRequest != null && rideRequest['status'] == 'pending';
  }

  Future<Map<String, dynamic>?> _routeFor(String line) async {
    final data = await _api.get('/routes');
    final items = (data['items'] as List<dynamic>? ?? const []);
    for (final raw in items) {
      final route = raw as Map<String, dynamic>;
      final code = (route['code'] as String?) ?? '';
      final name = (route['name'] as String?) ?? '';
      if (code == line || name == line) {
        final stations = (route['stations'] as List<dynamic>? ?? const []);
        final first = stations.isEmpty ? null : stations.first as Map<String, dynamic>;
        return {'route_id': route['id'], 'station_id': first?['id']};
      }
    }
    // No matching route: the server still accepts a request without a station.
    return null;
  }
}
