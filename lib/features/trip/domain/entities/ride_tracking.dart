import 'bus_request.dart';
import 'route_line.dart';

/// What the passenger tracker shows for a ride a driver accepted: the route,
/// the bus, the driver, where the bus is now and how far it is from the pickup.
class RideTracking {
  const RideTracking({
    required this.tripId,
    required this.status,
    required this.routeId,
    required this.routeName,
    required this.routeCode,
    required this.driverName,
    required this.driverPhone,
    this.driverId = '',
    required this.plate,
    required this.model,
    required this.locationStale,
    this.lat,
    this.lng,
    this.heading,
    this.etaMinutes,
    this.distanceKm,
    this.currentStationName,
    this.stopsRemaining,
    this.fare,
    this.driverRating,
    this.requestStatus = RideRequestStatus.unknown,
    this.routeLine,
    this.myRatingStars,
    this.myRatingComment,
  });

  final String tripId;

  /// The road line the bus drives, with its stops and which ones are behind it.
  final RouteLine? routeLine;

  /// What this passenger already rated this ride, when he did. The end-of-ride
  /// screen opens on his own stars instead of looking unrated.
  final int? myRatingStars;
  final String? myRatingComment;

  /// The trip state on the server: scheduled, active or completed.
  final String status;
  final String routeId;
  final String routeName;
  final String routeCode;
  final String driverName;
  final String driverPhone;
  final String driverId;
  final String plate;
  final String model;
  final double? lat;
  final double? lng;

  /// Which way the bus is pointing, in degrees clockwise from north.
  final double? heading;

  /// The last position the driver sent is old enough that the bus may have moved.
  final bool locationStale;
  final int? etaMinutes;
  final double? distanceKm;

  /// The station the bus is at now, and how many stops of the line are left
  /// after it: the banner and the counter on the ride screen.
  final String? currentStationName;
  final int? stopsRemaining;

  /// What this ride costs, and the driver's average from earlier rides.
  final double? fare;
  final double? driverRating;
  final RideRequestStatus requestStatus;

  /// A finished trip's tracker drops the fare, distance and duration; the
  /// completed screen reads them from the passenger's history row instead.
  RideTracking withFinishedRide({
    required double? fare,
    required double? distanceKm,
    required int? etaMinutes,
  }) => RideTracking(
    tripId: tripId,
    status: status,
    routeId: routeId,
    routeName: routeName,
    routeCode: routeCode,
    driverName: driverName,
    driverPhone: driverPhone,
    driverId: driverId,
    plate: plate,
    model: model,
    locationStale: locationStale,
    lat: lat,
    lng: lng,
    etaMinutes: etaMinutes ?? this.etaMinutes,
    distanceKm: distanceKm ?? this.distanceKm,
    currentStationName: currentStationName,
    stopsRemaining: stopsRemaining,
    fare: fare ?? this.fare,
    driverRating: driverRating,
    requestStatus: requestStatus,
  );

  bool get hasPosition => lat != null && lng != null;
  bool get canCallDriver => driverPhone.trim().isNotEmpty;
  bool get tripFinished => status == 'completed';
}
