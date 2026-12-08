import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/in_app_qwerty_keyboard.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color colordc2626 = Color(0xFFDC2626);
}

/// Multiline writing input area featuring live word count, keyword usage
/// indicators, and a focus-activated in-app game keyboard.
class DescribeSituationWritingArea extends StatelessWidget {
  /// Text editing controller managing the situation input text.
  final TextEditingController textController;

  /// Focus node attached to the text input field.
  final FocusNode focusNode;

  /// Whether typing is currently enabled.
  final bool enabled;

  /// The minimum number of words required for a valid submission.
  final int minWords;

  /// Current word count of the typed description.
  final int wordCount;

  /// List of target keywords successfully incorporated into the text.
  final List<String> usedKeywords;

  /// Theme accent color applied to indicators and borders.
  final Color color;

  /// Whether the active theme is in dark mode.
  final bool isDark;

  /// Creates a [DescribeSituationWritingArea] widget.
  const DescribeSituationWritingArea({
    super.key,
    required this.textController,
    required this.focusNode,
    this.enabled = true,
    required this.minWords,
    required this.wordCount,
    required this.usedKeywords,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppColorTokens>()!;
    final isMidnight = AppTheme.isMidnight(context);

    return TextFieldTapRegion(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(
              color: isDark ? Colors.black87 : Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black12,
                width: 1,
              ),
            ),
            padding: EdgeInsets.all(16.r),
            child: Column(
              children: [
                TextField(
                  key: const Key('describe_situation_input_field'),
                  controller: textController,
                  focusNode: focusNode,
                  enabled: enabled,
                  maxLines: 4,
                  keyboardType: TextInputType.none,
                  showCursor: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.none,
                  onTapOutside: (_) {
                    FocusManager.instance.primaryFocus?.unfocus();
                  },
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14.5.sp,
                    height: 1.45,
                  ),
                  decoration: InputDecoration(
                    hintText:
                        "Write your description here... (Tap any emoji below to view and add keywords)",
                    hintStyle: TextStyle(
                      fontFamily: 'Outfit',
                      color: isDark ? Colors.white38 : AppColors.slate400,
                      fontSize: 13.5.sp,
                      height: 1.4,
                    ),
                    border: InputBorder.none,
                  ),
                ),
                Divider(
                  color: isDark ? Colors.white10 : Colors.black12,
                  height: 20.h,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        "Keywords used: ${usedKeywords.length}",
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Builder(
                      builder: (context) {
                        final displayColor = wordCount >= minWords
                            ? (isDark
                                  ? tokens.gameCorrect
                                  : AppColors.emerald500)
                            : (isDark
                                  ? tokens.gameIncorrect
                                  : _LocalPalette.colordc2626);
                        return Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: displayColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Text(
                            "$wordCount / $minWords words",
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5.sp,
                              color: displayColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: focusNode,
            builder: (context, _) {
              final showKeyboard = enabled && focusNode.hasFocus;
              if (!showKeyboard) return const SizedBox.shrink();
              return Padding(
                padding: EdgeInsets.only(top: 12.h),
                child: InAppQwertyKeyboard(
                  keyPrefix: 'describe_situation_qwerty',
                  mode: InAppKeyboardMode.fullSentence,
                  actionType: InAppKeyboardAction.hide,
                  controller: textController,
                  accentColor: color,
                  isDark: isDark,
                  isMidnight: isMidnight,
                  onKeyTap: (ch) =>
                      InAppQwertyKeyboard.insertText(textController, ch),
                  onBackspace: () =>
                      InAppQwertyKeyboard.deleteBackward(textController),
                  onHide: () => focusNode.unfocus(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
