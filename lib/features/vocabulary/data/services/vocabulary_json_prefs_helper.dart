import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/data/services/json_prefs_helper.dart';

/// Defensive JSON serialization helpers over [SharedPreferences] for
/// Vocabulary vaults, gracefully recovering from malformed or corrupted payloads
/// without throwing or altering persisted schemas.
///
/// Delegates directly to [JsonPrefsHelper].
class VocabularyJsonPrefsHelper {
  VocabularyJsonPrefsHelper._();

  /// Reads and decodes a JSON object stored at [key], returning `null` if
  /// absent, invalid JSON, or not a JSON map.
  static Map<String, dynamic>? readJsonMap(
    SharedPreferences prefs,
    String key,
  ) => JsonPrefsHelper.readJsonMap(prefs, key);

  /// Reads and decodes a JSON map list stored via `prefs.getStringList(key)`,
  /// skipping any individually corrupted JSON entries instead of crashing.
  static List<Map<String, dynamic>> readJsonMapList(
    SharedPreferences prefs,
    String key,
  ) => JsonPrefsHelper.readJsonMapList(prefs, key);

  /// Encodes and persists [value] as a JSON string at [key].
  static Future<bool> writeJsonMap(
    SharedPreferences prefs,
    String key,
    Map<String, dynamic> value,
  ) => JsonPrefsHelper.writeJsonMap(prefs, key, value);

  /// Encodes and persists [items] as a JSON `StringList` at [key].
  static Future<bool> writeJsonMapList(
    SharedPreferences prefs,
    String key,
    List<Map<String, dynamic>> items,
  ) => JsonPrefsHelper.writeJsonMapList(prefs, key, items);
}
