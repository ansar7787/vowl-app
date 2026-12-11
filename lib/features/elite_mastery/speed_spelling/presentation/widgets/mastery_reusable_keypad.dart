import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Color-coded reusable arcade keypad for Mastery Speed Spelling.
///
/// Separates a fixed 5-key Vowel Strip (`a e i o u`) from a balanced reusable
/// Consonant Pad so every key stays >=48dp across 320dp–430dp+ screens and
/// double letters (`miss`, `bell`, `off`, `classes`) are never given away.
class MasteryReusableKeypad extends StatelessWidget {
  final List<String> vowelKeys;
  final List<String> consonantKeys;
  final bool enabled;
  final bool isDark;
  final Color primaryColor;
  final ValueChanged<String> onKeyTap;

  const MasteryReusableKeypad({
    super.key,
    required this.vowelKeys,
    required this.consonantKeys,
    required this.enabled,
    required this.isDark,
    required this.primaryColor,
    required this.onKeyTap,
  });

  @override
  Widget build(BuildContext context) {
    final firstRowCount = consonantKeys.length > 5
        ? (consonantKeys.length / 2).ceil()
        : consonantKeys.length;
    final topConsonants = consonantKeys.take(firstRowCount).toList();
    final bottomConsonants = consonantKeys.skip(firstRowCount).toList();

    return Column(
      key: const Key('speed_spelling_reusable_keypad'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Vowel Strip (5 keys: a e i o u)
        Row(
          children: List.generate(vowelKeys.length, (i) {
            final letter = vowelKeys[i];
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: i < vowelKeys.length - 1 ? 6.w : 0,
                ),
                child: _ArcadeKey(
                  key: Key('speed_spelling_key_$letter'),
                  letter: letter,
                  isVowel: true,
                  enabled: enabled,
                  isDark: isDark,
                  primaryColor: primaryColor,
                  onTap: () => onKeyTap(letter),
                ),
              ),
            );
          }),
        ),
        if (topConsonants.isNotEmpty) ...[
          SizedBox(height: 8.h),
          _buildConsonantRow(topConsonants),
        ],
        if (bottomConsonants.isNotEmpty) ...[
          SizedBox(height: 8.h),
          _buildConsonantRow(bottomConsonants),
        ],
      ],
    );
  }

  Widget _buildConsonantRow(List<String> keys) {
    return Row(
      children: List.generate(keys.length, (i) {
        final letter = keys[i];
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < keys.length - 1 ? 6.w : 0),
            child: _ArcadeKey(
              key: Key('speed_spelling_key_$letter'),
              letter: letter,
              isVowel: false,
              enabled: enabled,
              isDark: isDark,
              primaryColor: primaryColor,
              onTap: () => onKeyTap(letter),
            ),
          ),
        );
      }),
    );
  }
}

class _ArcadeKey extends StatelessWidget {
  final String letter;
  final bool isVowel;
  final bool enabled;
  final bool isDark;
  final Color primaryColor;
  final VoidCallback onTap;

  const _ArcadeKey({
    super.key,
    required this.letter,
    required this.isVowel,
    required this.enabled,
    required this.isDark,
    required this.primaryColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isVowel
        ? primaryColor.withValues(alpha: isDark ? 0.22 : 0.12)
        : (isDark ? AppColors.slate800 : Colors.white);
    final borderColor = isVowel
        ? primaryColor.withValues(alpha: 0.45)
        : (isDark ? AppColors.slate700 : AppColors.slate300);
    final textColor = isVowel
        ? (isDark ? Colors.white : primaryColor)
        : (isDark ? Colors.white : AppColors.slate900);

    return Semantics(
      button: enabled,
      enabled: enabled,
      label: 'Key ${letter.toUpperCase()}',
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: ScaleButton(
          onTap: enabled ? onTap : null,
          scaleDown: 0.92,
          debounceDuration: Duration.zero,
          child: Container(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 50),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: borderColor, width: 1.3),
              boxShadow: isDark
                  ? const []
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Text(
              letter.toUpperCase(),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
