/// Defensive JSON coercion and CEFR band helpers shared across phased
/// categories (Vocabulary, Elite Mastery, etc.) without altering existing
/// JSON schemas.
class PhaseParseUtils {
  PhaseParseUtils._();

  /// Maps curriculum level (`1..200`) to its CEFR tier (`A2`..`C2`).
  static String cefrForLevel(int level) {
    if (level <= 40) return 'A2';
    if (level <= 80) return 'B1';
    if (level <= 120) return 'B2';
    if (level <= 160) return 'C1';
    return 'C2';
  }

  /// Resolves CEFR from an optional JSON value, falling back to [cefrForLevel].
  static String resolveCefr(dynamic rawCefr, {required int level}) {
    final trimmed = rawCefr?.toString().trim() ?? '';
    return trimmed.isNotEmpty ? trimmed.toUpperCase() : cefrForLevel(level);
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

  /// Coerces dynamic numeric/string JSON values safely into `double`.
  static double asDouble(dynamic value, {double fallback = 0.0}) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.trim()) ?? fallback;
    }
    return fallback;
  }

  /// Coerces dynamic JSON values safely into `String`.
  static String asString(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    if (value is String) return value;
    return value.toString();
  }

  /// Coerces dynamic JSON lists into `List<String>`, skipping null entries.
  static List<String> asStringList(
    dynamic value, {
    bool skipEmpty = false,
    bool trim = false,
  }) {
    if (value is! List) return const <String>[];
    final result = <String>[];
    for (final item in value) {
      if (item == null) continue;
      final str = trim ? item.toString().trim() : item.toString();
      if (skipEmpty && str.isEmpty) continue;
      result.add(str);
    }
    return result;
  }

  /// Coerces dynamic JSON lists into `List<int>`, skipping unparsable entries.
  static List<int> asIntList(dynamic value) {
    if (value is! List) return const <int>[];
    final result = <int>[];
    for (final item in value) {
      if (item is int) {
        result.add(item);
      } else if (item is num) {
        result.add(item.toInt());
      } else if (item is String) {
        final parsed = int.tryParse(item.trim());
        if (parsed != null) result.add(parsed);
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
