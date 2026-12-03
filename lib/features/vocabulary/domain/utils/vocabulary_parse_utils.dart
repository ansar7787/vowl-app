/// Defensive JSON coercion and CEFR band helpers shared across the
/// 12 Vocabulary games without altering existing JSON schemas.
class VocabularyParseUtils {
  VocabularyParseUtils._();

  /// Maps curriculum level (`1..200`) to its CEFR tier (`A2`..`C2`).
  static String cefrForLevel(int level) {
    if (level <= 40) return 'A2';
    if (level <= 80) return 'B1';
    if (level <= 120) return 'B2';
    if (level <= 160) return 'C1';
    return 'C2';
  }

  /// Coerces dynamic numeric/string JSON values safely into `int`.
  static int asInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      return int.tryParse(value.trim()) ?? fallback;
    }
    return fallback;
  }

  /// Coerces dynamic JSON values safely into trimmed `String`.
  static String asString(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    if (value is String) return value;
    return value.toString();
  }

  /// Coerces dynamic JSON lists into `List<String>`, skipping null entries.
  static List<String> asStringList(dynamic value) {
    if (value is! List) return const <String>[];
    final result = <String>[];
    for (final item in value) {
      if (item != null) {
        result.add(item.toString());
      }
    }
    return result;
  }

  /// Coerces dynamic localized JSON maps (`{'en': '...', ...}`) cleanly.
  static Map<String, String> asLocalizedMap(dynamic value) {
    if (value is! Map) return const <String, String>{};
    final result = <String, String>{};
    value.forEach((key, val) {
      if (key != null && val != null) {
        result[key.toString()] = val.toString();
      }
    });
    return result;
  }
}
