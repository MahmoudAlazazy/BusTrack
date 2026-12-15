import '../../../../core/network/api_client.dart';
import '../../domain/entities/ride_history_item.dart';
import '../../domain/repositories/ride_history_repository.dart';

class RideHistoryApiRepository implements RideHistoryRepository {
  RideHistoryApiRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<RideHistoryItem>> pastRides() async {
    final data = await _api.get('/passenger/history');
    final items = (data['items'] as List<dynamic>? ?? const []);
    return items.map((raw) {
      final row = raw as Map<String, dynamic>;
      final pickup = (row['pickup'] as Map<String, dynamic>?) ?? const {};
      final dropoff = (row['dropoff'] as Map<String, dynamic>?) ?? const {};
      final driver = row['driver'] as Map<String, dynamic>?;
      return RideHistoryItem(
        id: row['id'] as String,
        status: (row['status'] as String?) ?? 'unknown',
        pickupLabel: (pickup['label'] as String?) ?? '',
        dropoffLabel: dropoff['label'] as String?,
        passengers: _int(row['passengers_count']),
        tripId: row['trip_id'] as String?,
        fare: _double(row['fare']),
        distanceKm: row['distance_km'] == null ? null : _double(row['distance_km']),
        createdAt: DateTime.tryParse((row['created_at'] as String?) ?? '')?.toLocal() ?? DateTime.now(),
        driverName: driver?['full_name'] as String?,
      );
    }).toList(growable: false);
  }
}

/// The API sends numbers, but a `numeric` column can arrive as a string; read
/// both without throwing.
int _int(Object? value) => switch (value) {
      final num n => n.toInt(),
      final String s => int.tryParse(s.split('.').first) ?? 0,
      _ => 0,
    };

double _double(Object? value) => switch (value) {
      final num n => n.toDouble(),
      final String s => double.tryParse(s) ?? 0,
      _ => 0,
    };
