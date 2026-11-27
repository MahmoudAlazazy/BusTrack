enum BusRequestStatus { idle, loading, accepted, failed }

class BusRequest {
  const BusRequest({required this.line, required this.destination});

  final String line;
  final String destination;
}
