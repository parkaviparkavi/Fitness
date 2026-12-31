import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/walk_entry.dart';

class WalkData {
  const WalkData({
    required this.entries,
    required this.weeklyTargetKm,
    required this.hasWeeklyTarget,
  });

  final List<WalkEntry> entries;
  final double weeklyTargetKm;
  final bool hasWeeklyTarget;
}

class WalkStore {
  const WalkStore();

  static const _entriesKey = 'walk_entries';
  static const _targetKey = 'weekly_target_km';
  static const defaultWeeklyTargetKm = 25.0;

  Future<WalkData> load() async {
    final preferences = await SharedPreferences.getInstance();
    final encodedEntries = preferences.getString(_entriesKey);
    final entries = encodedEntries == null
        ? <WalkEntry>[]
        : (jsonDecode(encodedEntries) as List<dynamic>)
              .map((item) => WalkEntry.fromJson(item as Map<String, dynamic>))
              .toList();
    final savedTargetKm = preferences.getDouble(_targetKey);

    return WalkData(
      entries: entries,
      weeklyTargetKm: savedTargetKm ?? defaultWeeklyTargetKm,
      hasWeeklyTarget: savedTargetKm != null,
    );
  }

  Future<void> saveEntries(List<WalkEntry> entries) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _entriesKey,
      jsonEncode(entries.map((entry) => entry.toJson()).toList()),
    );
    if (!saved) {
      throw StateError('Walk log could not be saved on this device.');
    }
  }

  Future<void> saveWeeklyTarget(double targetKm) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setDouble(_targetKey, targetKm);
    if (!saved) {
      throw StateError('Weekly target could not be saved on this device.');
    }
  }
}
