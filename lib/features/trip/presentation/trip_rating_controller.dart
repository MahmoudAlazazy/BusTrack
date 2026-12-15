import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../domain/usecases/rate_trip.dart';

/// Holds the state of the rating form so the completed screen only renders it.
class TripRatingController extends ChangeNotifier {
  TripRatingController({required RateTrip rateTrip, required this.tripId})
      : _rateTrip = rateTrip;

  final RateTrip _rateTrip;
  final String tripId;

  bool sending = false;
  bool sent = false;
  String? error;

  Future<void> submit({required int stars, String? comment}) async {
    if (sending || stars < 1) return;
    sending = true;
    error = null;
    notifyListeners();
    try {
      await _rateTrip(RateTripParams(tripId: tripId, stars: stars, comment: comment));
      sent = true;
    } on ApiException catch (e) {
      error = e.message;
    } finally {
      sending = false;
      notifyListeners();
    }
  }
}
