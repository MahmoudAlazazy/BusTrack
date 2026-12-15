import 'package:bustrcker/features/history/presentation/trip_date_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the history card prints his date and clock, in Arabic', () {
    expect(TripDateFormat.day(DateTime(2026, 11, 23, 17, 20)), 'الإثنين، 23 نوفمبر 2026');
    expect(TripDateFormat.clock(DateTime(2026, 11, 23, 17, 20)), '05:20 م');
    expect(TripDateFormat.day(DateTime(2026, 3, 1, 8, 5)), 'الأحد، 1 مارس 2026');
    expect(TripDateFormat.clock(DateTime(2026, 3, 1, 8, 5)), '08:05 ص');
    expect(TripDateFormat.clock(DateTime(2026, 3, 1, 0, 30)), '12:30 ص');
  });
}
