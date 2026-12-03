import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Defensive JSON serialization helpers over [SharedPreferences] for
/// Vocabulary vaults, gracefully recovering from malformed or corrupted payloads
/// without throwing or altering persisted schemas.
class VocabularyJsonPrefsHelper {
  VocabularyJsonPrefsHelper._();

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

  /// Encodes and persists [items] as a JSON `StringList` at [key].
  static Future<bool> writeJsonMapList(
    SharedPreferences prefs,
    String key,
    List<Map<String, dynamic>> items,
  ) {
    return prefs.setStringList(key, items.map(jsonEncode).toList());
  }
}
