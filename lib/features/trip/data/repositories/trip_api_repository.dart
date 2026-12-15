import '../../domain/entities/bus_request.dart';
import '../../domain/entities/ride_tracking.dart';
import '../../domain/entities/route_line.dart';
import '../../domain/repositories/trip_repository.dart';
import '../../../../core/network/api_client.dart';

/// Ride requests and live tracking are real calls on the API: the request is
/// created for the route the passenger tapped, and the tracker reads the trip
/// the driver accepted it onto.
class TripApiRepository implements TripRepository {
  TripApiRepository(this._api);

  final ApiClient _api;

  @override
  Future<String?> requestBus(BusRequest request) async {
    final route = await _routeFor(request.line);
    final body = <String, dynamic>{'passengers_count': 1};
    final stationId = route?['station_id'] as String?;
    if (stationId != null) body['pickup_station_id'] = stationId;

    final created = await _api.post('/passenger/requests', body: body);
    final rideRequest = created['request'] as Map<String, dynamic>?;
    if (rideRequest == null || rideRequest['status'] != 'pending') return null;
    return rideRequest['id'] as String?;
  }

  @override
  Future<RideRequestSnapshot> requestStatus(String requestId) async {
    final data = await _api.get('/passenger/requests/$requestId');
    final request = data['request'] as Map<String, dynamic>?;
    return RideRequestSnapshot(
      id: (request?['id'] as String?) ?? requestId,
      status: _status(request?['status'] as String?),
      tripId: request?['trip_id'] as String?,
    );
  }

  @override
  Future<void> cancelRequest(String requestId) async {
    await _api.post('/passenger/requests/$requestId/cancel');
  }

  @override
  Future<void> rateTrip(String tripId, int stars, {String? comment}) async {
    await _api.post(
      '/passenger/trips/$tripId/rating',
      body: {
        'stars': stars,
        if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
      },
    );
  }

  @override
  Future<RideTracking> trackRide(String tripId) async {
    final data = await _api.get('/passenger/trips/$tripId/track');
    final driver = (data['driver'] as Map<String, dynamic>?) ?? const {};
    final bus = (data['bus'] as Map<String, dynamic>?) ?? const {};
    final route = (data['route'] as Map<String, dynamic>?) ?? const {};
    final location = (data['location'] as Map<String, dynamic>?) ?? const {};
    final myRequest = (data['my_request'] as Map<String, dynamic>?) ?? const {};
    final currentStation = (data['current_station'] as Map<String, dynamic>?) ?? const {};
    return RideTracking(
      tripId: (data['trip_id'] as String?) ?? tripId,
      status: (data['status'] as String?) ?? 'unknown',
      routeId: _text(route['id']),
      routeName: _text(route['name']),
      routeCode: _text(route['code']),
      driverName: _text(driver['full_name']),
      driverPhone: _text(driver['phone']),
      driverId: _text(driver['id']),
      plate: _text(bus['plate_number']),
      model: _text(bus['model']),
      lat: _number(location['lat']),
      lng: _number(location['lng']),
      heading: _number(location['heading']),
      locationStale: location['stale'] == true,
      etaMinutes: _whole(data['eta_minutes']),
      distanceKm: _number(data['distance_km']),
      currentStationName: currentStation['name'] as String?,
      stopsRemaining: _whole(data['stops_remaining']),
      fare: _number(data['fare']),
      driverRating: _number(driver['rating']),
      requestStatus: _status(myRequest['status'] as String?),
      myRatingStars: ((data['my_rating'] as Map<String, dynamic>?)?['stars'] as num?)?.toInt(),
      myRatingComment: (data['my_rating'] as Map<String, dynamic>?)?['comment'] as String?,
      routeLine: _routeLine(data),
    );
  }

  RideRequestStatus _status(String? raw) => switch (raw) {
        'pending' => RideRequestStatus.pending,
        'accepted' => RideRequestStatus.accepted,
        'declined' => RideRequestStatus.declined,
        'expired' => RideRequestStatus.expired,
        'cancelled' => RideRequestStatus.cancelled,
        'completed' => RideRequestStatus.completed,
        _ => RideRequestStatus.unknown,
      };

  /// Numbers are read as number-or-string: a numeric column that arrives as
  /// text must not crash a cast.
  static double? _number(Object? raw) {
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw.trim());
    return null;
  }

  static int? _whole(Object? raw) {
    final value = _number(raw);
    return value?.round();
  }

  static String _text(Object? raw) => raw is String ? raw : '';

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

  /// The route's road line and stops. Null when the server has no geometry yet,
  /// so the map can fall back instead of drawing something invented.
  RouteLine? _routeLine(Map<String, dynamic> data) {
    final shapeRaw = data['route_shape'];
    final stopsRaw = data['stations'];
    final shape = <RoutePoint>[
      if (shapeRaw is List)
        for (final point in shapeRaw)
          if (point is List && point.length >= 2 && _number(point[0]) != null && _number(point[1]) != null)
            RoutePoint(_number(point[0])!, _number(point[1])!),
    ];
    final stops = <RouteStop>[
      if (stopsRaw is List)
        for (final raw in stopsRaw)
          if (raw is Map && _number(raw['lat']) != null && _number(raw['lng']) != null)
            RouteStop(
              name: _text(raw['name']),
              lat: _number(raw['lat'])!,
              lng: _number(raw['lng'])!,
              passed: raw['passed'] == true,
            ),
    ];
    if (shape.isEmpty && stops.isEmpty) return null;
    return RouteLine(shape: shape, stops: stops);
  }
}
