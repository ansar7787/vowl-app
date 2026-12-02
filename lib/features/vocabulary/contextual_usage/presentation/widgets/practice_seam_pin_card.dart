import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_audio_controls.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_translate_bar.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/practice_seam_recall_input.dart';

/// Step 2 of Practice: magnetic split-sentence seam where the learner pins
/// or recalls from context the exact contextual word to unite both halves.
class PracticeSeamPinCard extends StatelessWidget {
  final ContextSeamChallenge seam;
  final String? selectedWord;
  final bool isCompleted;
  final bool hintActive;
  final int shakeCount;
  final bool isSlowSpeech;
  final bool isRecallMode;
  final ValueChanged<String> onOptionSelected;
  final VoidCallback onSpeak;
  final VoidCallback? onToggleSlowSpeech;
  final VoidCallback? onToggleRecallMode;
  final bool isDark;

  const PracticeSeamPinCard({
    super.key,
    required this.seam,
    required this.selectedWord,
    required this.isCompleted,
    required this.hintActive,
    required this.shakeCount,
    required this.onOptionSelected,
    required this.onSpeak,
    required this.isDark,
    this.isSlowSpeech = false,
    this.isRecallMode = false,
    this.onToggleSlowSpeech,
    this.onToggleRecallMode,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    Widget card = ShakeableWrapper(
      shakeCount: shakeCount,
      offset: 4.0,
      duration: const Duration(milliseconds: 260),
      child: RepaintBoundary(
        child: Container(
          key: const Key('practice_seam_card'),
          width: double.infinity,
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: isDark ? AppColors.slate900 : Colors.white,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: isCompleted
                  ? AppColors.emerald500
                  : AppColors.indigo500.withValues(alpha: 0.45),
              width: 1.6,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (isCompleted
                                  ? AppColors.emerald500
                                  : AppColors.indigo500)
                              .withValues(alpha: isDark ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(
                        ContextualUsageTokens.tagRadius,
                      ),
                    ),
                    child: Text(
                      isCompleted
                          ? context.tr(
                              'contextual_usage_ui.seam_locked',
                              fallback: 'Correct ✓',
                            )
                          : context.tr(
                              'contextual_usage_ui.seam_step2_title',
                              fallback: 'Part 2 · Complete the sentence',
                            ),
                      softWrap: true,
                      style: ContextualUsageTokens.label(
                        isCompleted
                            ? AppColors.emerald500
                            : AppColors.indigo500,
                      ),
                    ),
                  ),
                  ContextAudioControls(
                    accent: AppColors.indigo500,
                    isDark: isDark,
                    isSlowSpeech: isSlowSpeech,
                    onSpeak: onSpeak,
                    onToggleSlowSpeech: onToggleSlowSpeech,
                    listenButtonKey: const Key('practice_tts_button'),
                    slowButtonKey: const Key('practice_slow_tts_btn'),
                    listenSemanticsLabel: context.tr(
                      'contextual_usage_ui.listen_completed_a11y',
                      fallback: 'Listen to full sentence',
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 16.h),
                decoration: BoxDecoration(
                  color: ContextualUsageTokens.innerSurface(isDark),
                  borderRadius: BorderRadius.circular(
                    ContextualUsageTokens.innerRadius,
                  ),
                ),
                child: Text.rich(
                  TextSpan(
                    style: ContextualUsageTokens.prompt(isDark),
                    children: [
                      TextSpan(text: seam.beforeBlank),
                      TextSpan(
                        text: isCompleted
                            ? ' ${seam.correctWord} '
                            : ' [  ?  ] ',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isCompleted
                              ? AppColors.emerald500
                              : AppColors.indigo500,
                          decoration: isCompleted
                              ? TextDecoration.underline
                              : TextDecoration.none,
                          decorationThickness: 2,
                        ),
                      ),
                      TextSpan(text: seam.afterBlank),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  softWrap: true,
                ),
              ),
              if (hintActive && !isCompleted && seam.hint.isNotEmpty) ...[
                SizedBox(height: 10.h),
                Container(
                  key: const Key('practice_seam_hint_banner'),
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: AppColors.amber500.withValues(
                      alpha: isDark ? 0.16 : 0.1,
                    ),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    seam.hint,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? Colors.amber.shade200
                          : Colors.amber.shade900,
                    ),
                  ),
                ),
              ],
              SizedBox(height: 8.h),
              ContextTranslateBar(
                key: ValueKey(
                  'practice_seam_translate_${seam.correctWord}_${seam.beforeBlank.hashCode}',
                ),
                originalText: isCompleted
                    ? '${seam.beforeBlank}${seam.correctWord}${seam.afterBlank}'
                    : '${seam.beforeBlank}...${seam.afterBlank}',
                accentColor: isCompleted
                    ? AppColors.emerald500
                    : AppColors.indigo500,
              ),
              SizedBox(height: 10.h),
              if (isRecallMode && !isCompleted)
                PracticeSeamRecallInput(
                  key: ValueKey(
                    'recall_${seam.correctWord}_${seam.beforeBlank.hashCode}',
                  ),
                  firstLetter: seam.correctWord.isNotEmpty
                      ? seam.correctWord[0]
                      : '',
                  isDark: isDark,
                  onSubmit: onOptionSelected,
                  onShowChoices: onToggleRecallMode,
                )
              else ...[
                Row(
                  children: List.generate(seam.options.length, (i) {
                    final opt = seam.options[i];
                    final isSelected = selectedWord == opt;
                    final isRightOpt =
                        opt.trim().toLowerCase() ==
                        seam.correctWord.trim().toLowerCase();

                    final Color borderColor;
                    final Color fillColor;
                    if (isCompleted && isRightOpt) {
                      borderColor = AppColors.emerald500;
                      fillColor = AppColors.emerald500.withValues(
                        alpha: isDark ? 0.22 : 0.12,
                      );
                    } else if (isSelected && !isRightOpt) {
                      borderColor = AppColors.rose500;
                      fillColor = AppColors.rose500.withValues(
                        alpha: isDark ? 0.2 : 0.1,
                      );
                    } else {
                      borderColor = AppColors.indigo500.withValues(alpha: 0.45);
                      fillColor = isDark
                          ? AppColors.slate800
                          : AppColors.indigo500.withValues(alpha: 0.06);
                    }

                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: i < seam.options.length - 1 ? 10.w : 0,
                        ),
                        child: ScaleButton(
                          onTap: isCompleted
                              ? () {}
                              : () => onOptionSelected(opt),
                          child: Container(
                            key: Key('practice_seam_pin_${opt.toLowerCase()}'),
                            constraints: BoxConstraints(minHeight: 48.h),
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 12.h,
                            ),
                            decoration: BoxDecoration(
                              color: fillColor,
                              borderRadius: BorderRadius.circular(14.r),
                              border: Border.all(
                                color: borderColor,
                                width: 1.6,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              opt,
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: ContextualUsageTokens.title(
                                isDark ? Colors.white : AppColors.slate900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                if (!isCompleted && onToggleRecallMode != null) ...[
                  SizedBox(height: 8.h),
                  Align(
                    alignment: Alignment.center,
                    child: TextButton.icon(
                      key: const Key('practice_seam_toggle_recall_btn'),
                      onPressed: onToggleRecallMode,
                      icon: Icon(Icons.keyboard_rounded, size: 16.r),
                      label: Text(
                        context.tr(
                          'contextual_usage_ui.type_recall',
                          fallback: 'Type your answer',
                        ),
                        style: ContextualUsageTokens.label(AppColors.indigo500),
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );

    if (reduceMotion) return card;
    return card.animate().fadeIn(duration: 240.ms).slideY(begin: 0.05, end: 0);
  }
}
