/// One finished (or cancelled) ride, as the API returns it.
class RideHistoryItem {
  const RideHistoryItem({
    required this.id,
    required this.status,
    required this.pickupLabel,
    required this.dropoffLabel,
    required this.passengers,
    required this.fare,
    required this.distanceKm,
    required this.createdAt,
    required this.driverName,
    this.tripId,
  });

  final String id;
  final String status;
  final String pickupLabel;
  final String? dropoffLabel;
  final int passengers;
  final double fare;
  final double? distanceKm;
  final DateTime createdAt;
  final String? driverName;

  /// The trip this ride ran on, when the server still knows it.
  final String? tripId;

  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled' || status == 'declined' || status == 'expired';
}
