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

  const Bus({
    required this.line,
    required this.route,
    required this.eta,
    required this.distance,
    this.seats = 0,
    this.driverName = '',
    this.driverRating,
  });
}
