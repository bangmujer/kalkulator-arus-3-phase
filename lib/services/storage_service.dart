import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/calculation.dart';

class StorageService {
  StorageService._();

  static final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  static const _themeKey = 'arus3phase_is_light';
  static const _historyKey = 'arus3phase_history';

  static Future<bool> loadLightTheme() async {
    return await _prefs.getBool(_themeKey) ?? false;
  }

  static Future<void> saveLightTheme(bool value) async {
    await _prefs.setBool(_themeKey, value);
  }

  static Future<List<HistoryEntry>> loadHistory() async {
    final raw = await _prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return <HistoryEntry>[];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => HistoryEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return <HistoryEntry>[];
    }
  }

  static Future<void> saveHistory(List<HistoryEntry> history) async {
    final raw = jsonEncode(history.map((entry) => entry.toJson()).toList());
    await _prefs.setString(_historyKey, raw);
  }

  static Future<void> clearAppData() async {
    await _prefs.clear(allowList: <String>{_themeKey, _historyKey});
  }
}
