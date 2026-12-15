/// A place the passenger keeps on the saved-places screen. The id is null
/// until the server has stored it.
class SavedPlace {
  final String? id;
  final String label;
  final String address;
  final double? lat;
  final double? lng;

  const SavedPlace({
    this.id,
    required this.label,
    required this.address,
    this.lat,
    this.lng,
  });

  SavedPlace copyWith({String? label, String? address, double? lat, double? lng}) =>
      SavedPlace(
        id: id,
        label: label ?? this.label,
        address: address ?? this.address,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
      );

  factory SavedPlace.fromJson(Map<String, dynamic> json) => SavedPlace(
    id: json['id']?.toString(),
    label: (json['label'] as String?) ?? '',
    address: (json['address'] as String?) ?? '',
    lat: _num(json['lat']),
    lng: _num(json['lng']),
  );

  static double? _num(Object? value) => switch (value) {
    num v => v.toDouble(),
    String v => double.tryParse(v),
    _ => null,
  };
}
