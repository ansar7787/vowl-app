import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/in_app_qwerty_keyboard.dart';

/// Shared in-app QWERTY keyboard strictly scoped to Vocabulary typing inputs.
///
/// Thin wrapper around [InAppQwertyKeyboard] using
/// [InAppKeyboardMode.compactLetters] (`showSpaceRow: false`) or
/// [InAppKeyboardMode.phrase] (`showSpaceRow: true`, appending `'`, Spacebar,
/// `-`), with zero OS keyboard popup (`TextInputType.none`) or autocomplete leaks.
class VocabularyInAppKeyboard extends StatelessWidget {
  final ValueChanged<String> onKeyTap;
  final VoidCallback onBackspace;
  final VoidCallback? onSubmit;
  final bool canSubmit;
  final bool enabled;
  final bool isDark;
  final bool isMidnight;
  final bool lowercase;
  final bool showSpaceRow;
  final String keyPrefix;

  const VocabularyInAppKeyboard({
    super.key,
    required this.onKeyTap,
    required this.onBackspace,
    this.onSubmit,
    this.canSubmit = false,
    this.enabled = true,
    required this.isDark,
    this.isMidnight = false,
    this.lowercase = true,
    this.showSpaceRow = false,
    this.keyPrefix = 'qwerty_key',
  });

  /// Inserts [text] cleanly at the current cursor/selection of [controller]
  /// and notifies [onChanged] with the updated full string.
  static void insertText(
    TextEditingController controller,
    String text, {
    ValueChanged<String>? onChanged,
  }) => InAppQwertyKeyboard.insertText(controller, text, onChanged: onChanged);

  /// Deletes the selected range or character immediately before the cursor in
  /// [controller], notifying [onChanged] with the updated full string.
  static void deleteBackward(
    TextEditingController controller, {
    ValueChanged<String>? onChanged,
  }) => InAppQwertyKeyboard.deleteBackward(controller, onChanged: onChanged);

  @override
  Widget build(BuildContext context) {
    return InAppQwertyKeyboard(
      onKeyTap: onKeyTap,
      onBackspace: onBackspace,
      onSubmit: onSubmit,
      canSubmit: canSubmit,
      enabled: enabled,
      isDark: isDark,
      isMidnight: isMidnight,
      lowercase: lowercase,
      keyPrefix: keyPrefix,
      mode: showSpaceRow
          ? InAppKeyboardMode.phrase
          : InAppKeyboardMode.compactLetters,
    );
  }
}
