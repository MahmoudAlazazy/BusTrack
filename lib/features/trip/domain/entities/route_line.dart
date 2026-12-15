/// One point of a route's road-following line.
class RoutePoint {
  const RoutePoint(this.lat, this.lng);
  final double lat;
  final double lng;
}

/// A stop on the line, and whether the bus has already passed it.
class RouteStop {
  const RouteStop({
    required this.name,
    required this.lat,
    required this.lng,
    required this.passed,
  });

  final String name;
  final double lat;
  final double lng;
  final bool passed;
}

/// The line the bus drives: the real road geometry from the first station to the
/// last, plus the stops on it. The map draws this instead of joining stops with
/// straight segments, and splits it at the bus to show what is behind and ahead.
class RouteLine {
  const RouteLine({required this.shape, required this.stops});

  final List<RoutePoint> shape;
  final List<RouteStop> stops;

  bool get isEmpty => shape.length < 2 && stops.isEmpty;

  /// The part of the line behind [position], and the part ahead of it.
  ///
  /// The split point is the shape vertex nearest the bus, so the two halves meet
  /// on the line itself rather than on a straight jump to the marker.
  (List<RoutePoint> behind, List<RoutePoint> ahead) splitAt(RoutePoint? position) {
    if (shape.length < 2 || position == null) {
      return (const <RoutePoint>[], shape);
    }
    var nearest = 0;
    var best = double.infinity;
    for (var index = 0; index < shape.length; index++) {
      final point = shape[index];
      final dLat = point.lat - position.lat;
      final dLng = point.lng - position.lng;
      final distance = dLat * dLat + dLng * dLng;
      if (distance < best) {
        best = distance;
        nearest = index;
      }
    }
    return (
      shape.sublist(0, nearest + 1),
      shape.sublist(nearest),
    );
  }
}
