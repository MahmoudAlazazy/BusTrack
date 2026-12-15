enum BusRequestStatus { idle, loading, accepted, failed }

/// What the server says about a ride request.
enum RideRequestStatus { pending, accepted, declined, expired, cancelled, completed, unknown }

class BusRequest {
  const BusRequest({required this.line, required this.destination});

  final String line;
  final String destination;
}

/// One of my requests as the server reports it: its state, and the trip a
/// driver accepted it onto. The trip id is what the tracker needs next.
class RideRequestSnapshot {
  const RideRequestSnapshot({
    required this.id,
    required this.status,
    this.tripId,
  });

  final String id;
  final RideRequestStatus status;
  final String? tripId;

  bool get isOpen =>
      status == RideRequestStatus.pending || status == RideRequestStatus.accepted;
}
