class Bus {
  final String line;
  final String route;

  /// The ETA the server computed for this trip, or "—" when it has none (no
  /// position, or a position too old to trust). It is never a local guess.
  final String eta;
  final String distance;
  final int seats;

  /// The driver as the server knows them; the rating is null until somebody
  /// rates a ride.
  final String driverName;
  final double? driverRating;

  /// ذهاب / عودة, from the route's direction on the server. Empty when the
  /// payload carries no direction, so the card can fall back instead of
  /// repeating the route name.
  final String direction;

  /// The bus's own plate, as the server holds it. Empty when the trip carries
  /// no vehicle.
  final String plate;

  /// The route's stops in order, and the index the bus is at now (-1 when the
  /// server has not placed it). The details screen shows the stops around that
  /// index instead of a fixed sample list.
  final List<String> stations;
  final int currentStationIndex;

  const Bus({
    required this.line,
    required this.route,
    required this.eta,
    required this.distance,
    this.seats = 0,
    this.driverName = '',
    this.driverRating,
    this.direction = '',
    this.plate = '',
    this.stations = const [],
    this.currentStationIndex = -1,
  });
}
