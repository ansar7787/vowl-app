import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;

/// Compact Wordle-style in-app QWERTY keyboard for timed Arena spelling rounds.
///
/// Renders deterministically inside the game viewport with 0ms open latency,
/// eliminating soft-IME height jumps and Android OEM keyboard differences.
class ArenaInAppKeyboard extends StatelessWidget {
  final ValueChanged<String> onKeyTap;
  final VoidCallback onBackspace;
  final VoidCallback? onSubmit;
  final bool canSubmit;
  final bool enabled;
  final bool isDark;
  final bool isMidnight;
  final bool lowercase;

  const ArenaInAppKeyboard({
    super.key,
    required this.onKeyTap,
    required this.onBackspace,
    this.onSubmit,
    this.canSubmit = false,
    this.enabled = true,
    required this.isDark,
    this.isMidnight = false,
    this.lowercase = false,
  });

  static const List<String> _row1 = [
    'Q',
    'W',
    'E',
    'R',
    'T',
    'Y',
    'U',
    'I',
    'O',
    'P',
  ];
  static const List<String> _row2 = [
    'A',
    'S',
    'D',
    'F',
    'G',
    'H',
    'J',
    'K',
    'L',
  ];
  static const List<String> _row3 = ['Z', 'X', 'C', 'V', 'B', 'N', 'M'];

  void _triggerKey(String letter) {
    if (!enabled) return;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
    onKeyTap(letter.toLowerCase());
  }

  void _triggerBackspace() {
    if (!enabled) return;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
    onBackspace();
  }

  void _triggerSubmit() {
    if (!enabled || !canSubmit || onSubmit == null) return;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    onSubmit!();
  }

  @override
  Widget build(BuildContext context) {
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
    final actionBg = isDark ? AppColors.slate700 : AppColors.slate200;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : AppColors.slate200,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: 10 letter keys (total flex = 100)
          Row(
            children: _row1
                .map(
                  (letter) => Expanded(
                    flex: 10,
                    child: _KeyboardLetterKey(
                      key: Key('arena_key_${letter.toLowerCase()}'),
                      letter: lowercase ? letter.toLowerCase() : letter,
                      keyBg: keyBg,
                      borderColor: keyBorder,
                      textColor: keyText,
                      onTap: () => _triggerKey(letter),
                    ),
                  ),
                )
                .toList(),
          ),
          SizedBox(height: 5.h),

          // Row 2: 9 centered keys + 5-flex spacers on each side (total flex = 100)
          Row(
            children: [
              const Spacer(flex: 5),
              ..._row2.map(
                (letter) => Expanded(
                  flex: 10,
                  child: _KeyboardLetterKey(
                    key: Key('arena_key_${letter.toLowerCase()}'),
                    letter: lowercase ? letter.toLowerCase() : letter,
                    keyBg: keyBg,
                    borderColor: keyBorder,
                    textColor: keyText,
                    onTap: () => _triggerKey(letter),
                  ),
                ),
              ),
              const Spacer(flex: 5),
            ],
          ),
          SizedBox(height: 5.h),

          // Row 3: Optional submit/spacer (flex 15) + 7 letter keys (70) + backspace (15)
          Row(
            children: [
              if (onSubmit != null)
                Expanded(
                  flex: 15,
                  child: _KeyboardActionKey(
                    key: const Key('arena_key_submit'),
                    icon: LucideIcons.check,
                    bgColor: canSubmit ? AppColors.indigo500 : actionBg,
                    borderColor: canSubmit ? AppColors.indigo500 : keyBorder,
                    iconColor: canSubmit
                        ? Colors.white
                        : (isDark ? AppColors.slate400 : AppColors.slate500),
                    onTap: _triggerSubmit,
                  ),
                )
              else
                const Spacer(flex: 15),
              ..._row3.map(
                (letter) => Expanded(
                  flex: 10,
                  child: _KeyboardLetterKey(
                    key: Key('arena_key_${letter.toLowerCase()}'),
                    letter: lowercase ? letter.toLowerCase() : letter,
                    keyBg: keyBg,
                    borderColor: keyBorder,
                    textColor: keyText,
                    onTap: () => _triggerKey(letter),
                  ),
                ),
              ),
              Expanded(
                flex: 15,
                child: _KeyboardActionKey(
                  key: const Key('arena_key_backspace'),
                  icon: LucideIcons.delete,
                  bgColor: actionBg,
                  borderColor: keyBorder,
                  iconColor: keyText,
                  onTap: _triggerBackspace,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KeyboardLetterKey extends StatefulWidget {
  final String letter;
  final Color keyBg;
  final Color borderColor;
  final Color textColor;
  final VoidCallback onTap;

  const _KeyboardLetterKey({
    super.key,
    required this.letter,
    required this.keyBg,
    required this.borderColor,
    required this.textColor,
    required this.onTap,
  });

  @override
  State<_KeyboardLetterKey> createState() => _KeyboardLetterKeyState();
}

class _KeyboardLetterKeyState extends State<_KeyboardLetterKey> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final activeBorder = _isPressed ? AppColors.indigo500 : widget.borderColor;
    final activeBg = _isPressed
        ? AppColors.indigo500.withValues(alpha: 0.14)
        : widget.keyBg;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 1.5.w),
      child: AnimatedScale(
        scale: _isPressed ? 0.92 : 1.0,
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
              height: math.max(34.0, 38.h),
              child: Center(
                child: Text(
                  widget.letter,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w800,
                    color: _isPressed ? AppColors.indigo500 : widget.textColor,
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

class _KeyboardActionKey extends StatefulWidget {
  final IconData icon;
  final Color bgColor;
  final Color borderColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _KeyboardActionKey({
    super.key,
    required this.icon,
    required this.bgColor,
    required this.borderColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  State<_KeyboardActionKey> createState() => _KeyboardActionKeyState();
}

class _KeyboardActionKeyState extends State<_KeyboardActionKey> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 1.5.w),
      child: AnimatedScale(
        scale: _isPressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 55),
        curve: Curves.easeOut,
        child: Material(
          color: widget.bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7.r),
            side: BorderSide(color: widget.borderColor, width: 0.8),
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
              height: math.max(34.0, 38.h),
              child: Center(
                child: Icon(widget.icon, size: 15.sp, color: widget.iconColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
