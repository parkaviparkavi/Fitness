class WalkEntry {
  const WalkEntry({
    required this.id,
    required this.date,
    required this.distanceKm,
    this.durationMinutes,
    this.location = '',
    this.note = '',
  });

  final String id;
  final DateTime date;
  final double distanceKm;
  final int? durationMinutes;
  final String location;
  final String note;

  DateTime get day => DateTime(date.year, date.month, date.day);

  Map<String, Object?> toJson() => {
    'id': id,
    'date':
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}',
    'distanceKm': distanceKm,
    'durationMinutes': durationMinutes,
    'location': location,
    'note': note,
  };

  factory WalkEntry.fromJson(Map<String, dynamic> json) {
    final duration = json['durationMinutes'];
    return WalkEntry(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      distanceKm: (json['distanceKm'] as num).toDouble(),
      durationMinutes: duration is num ? duration.toInt() : null,
      location: json['location'] as String? ?? '',
      note: json['note'] as String? ?? '',
    );
  }
}
