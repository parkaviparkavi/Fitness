import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/distance_unit.dart';
import '../models/walk_entry.dart';

class WalkData {
  const WalkData({
    required this.entries,
    required this.weeklyTargetKm,
    required this.distanceUnit,
    required this.hasWeeklyTarget,
  });

  final List<WalkEntry> entries;
  final double weeklyTargetKm;
  final DistanceUnit distanceUnit;
  final bool hasWeeklyTarget;
}

class WalkStore {
  const WalkStore();

  static const _entriesKey = 'walk_entries';
  static const _targetKey = 'weekly_target_km';
  static const _distanceUnitKey = 'distance_unit';
  static const _darkModeKey = 'dark_mode';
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
    final distanceUnit = DistanceUnit.fromStorage(
      preferences.getString(_distanceUnitKey),
    );

    return WalkData(
      entries: entries,
      weeklyTargetKm: savedTargetKm ?? defaultWeeklyTargetKm,
      distanceUnit: distanceUnit,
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

  Future<void> saveDistanceUnit(DistanceUnit distanceUnit) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _distanceUnitKey,
      distanceUnit.name,
    );
    if (!saved) {
      throw StateError('Distance unit could not be saved on this device.');
    }
  }

  Future<bool> loadDarkMode() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_darkModeKey) ?? false;
  }

  Future<void> saveDarkMode(bool isDarkMode) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setBool(_darkModeKey, isDarkMode);
    if (!saved) {
      throw StateError('Appearance setting could not be saved on this device.');
    }
  }

  Future<void> clearAllData() async {
    final preferences = await SharedPreferences.getInstance();
    for (final key in [
      _entriesKey,
      _targetKey,
      _distanceUnitKey,
      _darkModeKey,
    ]) {
      final removed = await preferences.remove(key);
      if (!removed) {
        throw StateError('App data could not be completely cleared.');
      }
    }
  }
}
