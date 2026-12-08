import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/in_app_qwerty_keyboard.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Styled multiline text area equipped with word counters, dynamic progress
/// tracking, and a focus-activated in-app game keyboard.
class DailyJournalScratchArea extends StatelessWidget {
  /// Controller managing the journal text entry.
  final TextEditingController controller;

  /// Focus node controlling input focus for the writing field.
  final FocusNode focusNode;

  /// Whether the quest has reached a completed or evaluated state.
  final bool isAnswered;

  /// Whether keyboard input is currently enabled (e.g. false during SpeakToConfirm).
  final bool enabled;

  /// Current number of completed words within the entry.
  final int wordCount;

  /// Normalized progress ratio representing length toward the target word threshold.
  final double journalProgress;

  /// Theme accent color applied to metrics and indicators.
  final Color color;

  /// Whether the active theme is in dark mode.
  final bool isDark;

  /// Creates a [DailyJournalScratchArea] widget.
  const DailyJournalScratchArea({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.isAnswered,
    this.enabled = true,
    required this.wordCount,
    required this.journalProgress,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppColorTokens>()!;
    final isMidnight = AppTheme.isMidnight(context);
    final canEdit = !isAnswered && enabled;

    return TextFieldTapRegion(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.grey.shade900
                  : const Color(0xFFFDF8EE), // Warm paper tint
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: isDark
                    ? Colors.white10
                    : const Color(0xFFE5D5C5), // Subtle paper border
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                TextField(
                  key: const Key('daily_journal_input_field'),
                  controller: controller,
                  focusNode: focusNode,
                  maxLines: 5,
                  enabled: canEdit,
                  keyboardType: TextInputType.none,
                  showCursor: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.none,
                  onTapOutside: (_) {
                    FocusManager.instance.primaryFocus?.unfocus();
                  },
                  style: TextStyle(
                    fontFamily: 'Spectral',
                    fontSize: 15.sp,
                    color: Theme.of(context).colorScheme.onSurface,
                    height: 1.5,
                    fontWeight: FontWeight.w400,
                  ),
                  decoration: InputDecoration(
                    hintText: "Start writing here...",
                    hintStyle: TextStyle(
                      fontFamily: 'Spectral',
                      fontSize: 15.sp,
                      color: isDark ? Colors.white30 : Colors.black38,
                    ),
                    border: InputBorder.none,
                  ),
                ),
                SizedBox(height: 16.h),
                Semantics(
                  label: "Word count: $wordCount words",
                  container: true,
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            "Word count:",
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.sp,
                              color: color,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Flexible(
                          child: Text(
                            "$wordCount words",
                            textAlign: TextAlign.end,
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.sp,
                              color: wordCount >= 10
                                  ? tokens.gameCorrect
                                  : tokens.gameIncorrect,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 8.h),
                Semantics(
                  label: "Journal progress",
                  value: "${(journalProgress * 100).round()} percent",
                  child: Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        height: 6.h,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : Colors.black12,
                          borderRadius: BorderRadius.circular(3.r),
                        ),
                      ),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: journalProgress,
                        child: AnimatedContainer(
                          duration: 300.milliseconds,
                          height: 6.h,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [color, color.withValues(alpha: 0.5)],
                            ),
                            borderRadius: BorderRadius.circular(3.r),
                            boxShadow: [
                              BoxShadow(
                                color: color.withValues(alpha: 0.4),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: focusNode,
            builder: (context, _) {
              final showKeyboard = canEdit && focusNode.hasFocus;
              if (!showKeyboard) return const SizedBox.shrink();
              return Padding(
                padding: EdgeInsets.only(top: 12.h),
                child: InAppQwertyKeyboard(
                  keyPrefix: 'daily_journal_qwerty',
                  mode: InAppKeyboardMode.fullSentence,
                  actionType: InAppKeyboardAction.hide,
                  controller: controller,
                  accentColor: color,
                  isDark: isDark,
                  isMidnight: isMidnight,
                  onKeyTap: (ch) =>
                      InAppQwertyKeyboard.insertText(controller, ch),
                  onBackspace: () =>
                      InAppQwertyKeyboard.deleteBackward(controller),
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
