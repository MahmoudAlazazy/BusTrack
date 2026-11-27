class Bus {
  final String line;
  final String route;
  final String eta;
  final String distance;
  final int seats;
  const Bus({
    required this.line,
    required this.route,
    required this.eta,
    required this.distance,
    this.seats = 0,
  });
}
