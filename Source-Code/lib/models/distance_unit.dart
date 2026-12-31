enum DistanceUnit {
  kilometers('km', 'Kilometers'),
  miles('mi', 'Miles');

  const DistanceUnit(this.abbreviation, this.label);

  static const double kilometersPerMile = 1.609344;

  final String abbreviation;
  final String label;

  double fromKilometers(double distanceKm) => switch (this) {
    kilometers => distanceKm,
    miles => distanceKm / kilometersPerMile,
  };

  double toKilometers(double distance) => switch (this) {
    kilometers => distance,
    miles => distance * kilometersPerMile,
  };

  String formatDistance(double distanceKm) {
    final distance = fromKilometers(distanceKm);
    return distance % 1 == 0
        ? distance.toStringAsFixed(0)
        : distance.toStringAsFixed(1);
  }

  static DistanceUnit fromStorage(String? value) => switch (value) {
    null || 'kilometers' => kilometers,
    'miles' => miles,
    _ => throw FormatException('Unknown distance unit: $value'),
  };
}
