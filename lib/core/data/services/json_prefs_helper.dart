import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Defensive JSON serialization helpers over [SharedPreferences] shared across
/// Vocabulary vaults and Elite Mastery progress stores, gracefully recovering
/// from malformed or corrupted payloads without throwing or altering schemas.
class JsonPrefsHelper {
  JsonPrefsHelper._();

  /// Reads and decodes a JSON object stored at [key], returning `null` if
  /// absent, invalid JSON, or not a JSON map.
  static Map<String, dynamic>? readJsonMap(
    SharedPreferences prefs,
    String key,
  ) {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  /// Reads and decodes a JSON array stored as a JSON string at [key],
  /// skipping any non-map or individually corrupted entries.
  static List<Map<String, dynamic>> readJsonStringArray(
    SharedPreferences prefs,
    String key,
  ) {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <Map<String, dynamic>>[];
      final parsed = <Map<String, dynamic>>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          parsed.add(item);
        } else if (item is Map) {
          parsed.add(Map<String, dynamic>.from(item));
        }
      }
      return parsed;
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  /// Reads and decodes a JSON map list stored via `prefs.getStringList(key)`,
  /// skipping any individually corrupted JSON entries instead of crashing.
  static List<Map<String, dynamic>> readJsonMapList(
    SharedPreferences prefs,
    String key,
  ) {
    final rawList = prefs.getStringList(key);
    if (rawList == null || rawList.isEmpty) return <Map<String, dynamic>>[];
    final parsed = <Map<String, dynamic>>[];
    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          parsed.add(decoded);
        } else if (decoded is Map) {
          parsed.add(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {}
    }
    return parsed;
  }

  /// Encodes and persists [value] as a JSON string at [key].
  static Future<bool> writeJsonMap(
    SharedPreferences prefs,
    String key,
    Map<String, dynamic> value,
  ) {
    return prefs.setString(key, jsonEncode(value));
  }

  /// Encodes and persists [items] as a JSON array string at [key].
  static Future<bool> writeJsonStringArray(
    SharedPreferences prefs,
    String key,
    List<Map<String, dynamic>> items,
  ) {
    return prefs.setString(key, jsonEncode(items));
  }

  /// Encodes and persists [items] as a JSON `StringList` at [key].
  static Future<bool> writeJsonMapList(
    SharedPreferences prefs,
    String key,
    List<Map<String, dynamic>> items,
  ) {
    return prefs.setStringList(key, items.map(jsonEncode).toList());
  }
}
