import 'package:vowl/core/domain/utils/phase_parse_utils.dart';

/// Defensive JSON coercion and CEFR band helpers shared across the
/// 12 Vocabulary games without altering existing JSON schemas.
///
/// Delegates to [PhaseParseUtils].
class VocabularyParseUtils {
  VocabularyParseUtils._();

  /// Maps curriculum level (`1..200`) to its CEFR tier (`A2`..`C2`).
  static String cefrForLevel(int level) => PhaseParseUtils.cefrForLevel(level);

  /// Coerces dynamic numeric/string JSON values safely into `int`.
  static int asInt(dynamic value, {int fallback = 0}) =>
      PhaseParseUtils.asInt(value, fallback: fallback);

  /// Coerces dynamic JSON values safely into trimmed `String`.
  static String asString(dynamic value, {String fallback = ''}) =>
      PhaseParseUtils.asString(value, fallback: fallback);

  /// Coerces dynamic JSON lists into `List<String>`, skipping null entries.
  static List<String> asStringList(dynamic value) =>
      PhaseParseUtils.asStringList(value);

  /// Coerces dynamic localized JSON maps (`{'en': '...', ...}`) cleanly.
  static Map<String, String> asLocalizedMap(dynamic value) =>
      PhaseParseUtils.asLocalizedMap(value);
}
