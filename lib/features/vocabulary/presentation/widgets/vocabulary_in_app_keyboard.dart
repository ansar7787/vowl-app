import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/in_app_qwerty_keyboard.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;

/// Shared in-app QWERTY keyboard strictly scoped to Vocabulary typing inputs.
///
/// Wraps [InAppQwertyKeyboard] for single-word recall (`showSpaceRow: false`)
/// and optionally appends a matched 4th row containing `'` / Spacebar / `-`
/// (`showSpaceRow: true`) for multi-word idioms and phrasal verbs, with zero OS
/// keyboard popup (`TextInputType.none`) or autocomplete answer leaks.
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
  }) {
    final current = controller.text;
    final sel = controller.selection;
    final rawStart = sel.isValid ? sel.start : current.length;
    final rawEnd = sel.isValid ? sel.end : current.length;
    final start = rawStart.clamp(0, current.length);
    final end = rawEnd.clamp(start, current.length);
    final nextText = current.replaceRange(start, end, text);
    controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: start + text.length),
    );
    onChanged?.call(nextText);
  }

  /// Deletes the selected range or character immediately before the cursor in
  /// [controller], notifying [onChanged] with the updated full string.
  static void deleteBackward(
    TextEditingController controller, {
    ValueChanged<String>? onChanged,
  }) {
    final current = controller.text;
    if (current.isEmpty) return;
    final sel = controller.selection;
    final rawStart = sel.isValid ? sel.start : current.length;
    final rawEnd = sel.isValid ? sel.end : current.length;
    final start = rawStart.clamp(0, current.length);
    final end = rawEnd.clamp(start, current.length);
    if (start != end) {
      final nextText = current.replaceRange(start, end, '');
      controller.value = TextEditingValue(
        text: nextText,
        selection: TextSelection.collapsed(offset: start),
      );
      onChanged?.call(nextText);
      return;
    }
    if (start <= 0) return;
    final nextText = current.replaceRange(start - 1, start, '');
    controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: start - 1),
    );
    onChanged?.call(nextText);
  }

  void _emitExtraChar(String ch) {
    if (!enabled) return;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
    onKeyTap(ch);
  }

  @override
  Widget build(BuildContext context) {
    final coreKeyboard = InAppQwertyKeyboard(
      onKeyTap: onKeyTap,
      onBackspace: onBackspace,
      onSubmit: onSubmit,
      canSubmit: canSubmit,
      enabled: enabled,
      isDark: isDark,
      isMidnight: isMidnight,
      lowercase: lowercase,
      keyPrefix: keyPrefix,
    );

    if (!showSpaceRow) {
      return MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: coreKeyboard,
      );
    }

    final containerBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.slate900 : AppColors.slate100);
    final keyBg = isMidnight
        ? AppColors.slate800
        : (isDark ? AppColors.slate800 : Colors.white);
    final keyBorder = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate300);
    final keyText = isDark ? Colors.white : AppColors.slate900;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          coreKeyboard,
          SizedBox(height: 5.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: containerBg,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : AppColors.slate200,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: _SpaceRowKey(
                    key: Key('${keyPrefix}_apostrophe'),
                    label: "'",
                    keyBg: keyBg,
                    borderColor: keyBorder,
                    textColor: keyText,
                    onTap: enabled ? () => _emitExtraChar("'") : null,
                  ),
                ),
                SizedBox(width: 4.w),
                Expanded(
                  flex: 6,
                  child: _SpaceRowKey(
                    key: Key('${keyPrefix}_space'),
                    label: 'space',
                    keyBg: keyBg,
                    borderColor: keyBorder,
                    textColor: keyText,
                    onTap: enabled ? () => _emitExtraChar(' ') : null,
                  ),
                ),
                SizedBox(width: 4.w),
                Expanded(
                  flex: 2,
                  child: _SpaceRowKey(
                    key: Key('${keyPrefix}_hyphen'),
                    label: '-',
                    keyBg: keyBg,
                    borderColor: keyBorder,
                    textColor: keyText,
                    onTap: enabled ? () => _emitExtraChar('-') : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpaceRowKey extends StatefulWidget {
  final String label;
  final Color keyBg;
  final Color borderColor;
  final Color textColor;
  final VoidCallback? onTap;

  const _SpaceRowKey({
    super.key,
    required this.label,
    required this.keyBg,
    required this.borderColor,
    required this.textColor,
    required this.onTap,
  });

  @override
  State<_SpaceRowKey> createState() => _SpaceRowKeyState();
}

class _SpaceRowKeyState extends State<_SpaceRowKey> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final activeBorder = _isPressed ? AppColors.indigo500 : widget.borderColor;
    final activeBg = _isPressed
        ? AppColors.indigo500.withValues(alpha: 0.14)
        : widget.keyBg;

    return Semantics(
      button: true,
      label: widget.label == 'space' ? 'Space' : widget.label,
      child: AnimatedScale(
        scale: _isPressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 55),
        curve: Curves.easeOut,
        child: Material(
          color: activeBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7.r),
            side: BorderSide(
              color: activeBorder,
              width: _isPressed ? 1.2 : 0.8,
            ),
          ),
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (pressed) {
              if (_isPressed != pressed) {
                setState(() => _isPressed = pressed);
              }
            },
            borderRadius: BorderRadius.circular(7.r),
            child: SizedBox(
              height: math.max(34.0, 36.h),
              child: Center(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                    color: _isPressed
                        ? AppColors.indigo500
                        : widget.textColor.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
