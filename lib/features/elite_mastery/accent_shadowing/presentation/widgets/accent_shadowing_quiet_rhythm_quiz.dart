import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/phase_translate_bar.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Silent-environment Practice ear check: instead of skipping a pass for free,
/// learners listen and tap the stressed anchor word(s) to unlock the step.
class QuietStressTapQuiz extends StatefulWidget {
  final List<String> words;
  final Set<int> anchorIndices;
  final VoidCallback onPassed;

  const QuietStressTapQuiz({
    super.key,
    required this.words,
    required this.anchorIndices,
    required this.onPassed,
  });

  @override
  State<QuietStressTapQuiz> createState() => _QuietStressTapQuizState();
}

class _QuietStressTapQuizState extends State<QuietStressTapQuiz> {
  final ValueNotifier<Set<int>> _selected = ValueNotifier(<int>{});
  final ValueNotifier<String?> _feedback = ValueNotifier(null);

  Set<int> get _expectedAnchors =>
      widget.anchorIndices.isNotEmpty ? widget.anchorIndices : const {0};

  @override
  void didUpdateWidget(covariant QuietStressTapQuiz oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.words != widget.words ||
        oldWidget.anchorIndices.length != widget.anchorIndices.length) {
      _selected.value = <int>{};
      _feedback.value = null;
    }
  }

  @override
  void dispose() {
    _selected.dispose();
    _feedback.dispose();
    super.dispose();
  }

  void _toggle(int idx) {
    final next = Set<int>.from(_selected.value);
    if (!next.add(idx)) next.remove(idx);
    _selected.value = next;
    _feedback.value = null;

    if (next.length == _expectedAnchors.length) {
      final isExact =
          next.containsAll(_expectedAnchors) &&
          _expectedAnchors.containsAll(next);
      if (isExact) {
        widget.onPassed();
      } else {
        _feedback.value =
            'Listen once more — tap the ${_expectedAnchors.length} word(s) spoken loudest.';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    final goldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      CategoryColors.eliteMasteryDark,
    );

    return ValueListenableBuilder<Set<int>>(
      valueListenable: _selected,
      builder: (context, picked, _) {
        return Column(
          key: const Key('practice_quiet_stress_quiz'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Can\'t speak right now? Listen above and tap the ${_expectedAnchors.length} stressed word(s):',
              softWrap: true,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                color: secondaryInk,
              ),
            ),
            SizedBox(height: 8.h),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6.w,
              runSpacing: 6.h,
              children: List.generate(widget.words.length, (i) {
                final isPicked = picked.contains(i);
                return ScaleButton(
                  key: Key('quiet_stress_word_$i'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: () => _toggle(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: isPicked
                            ? CategoryColors.eliteMastery.withValues(
                                alpha: 0.18,
                              )
                            : (dark ? AppColors.slate800 : AppColors.slate100),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: isPicked
                              ? CategoryColors.eliteMastery
                              : (dark
                                    ? AppColors.slate700
                                    : AppColors.slate300),
                        ),
                      ),
                      child: Text(
                        widget.words[i],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: isPicked ? goldInk : primaryInk,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            ValueListenableBuilder<String?>(
              valueListenable: _feedback,
              builder: (context, msg, _) {
                if (msg == null) return const SizedBox.shrink();
                return Padding(
                  padding: EdgeInsets.only(top: 8.h),
                  child: Text(
                    msg,
                    softWrap: true,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: goldInk,
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

/// Translatable Practice hint card with Back to English toggle & native TTS.
class PracticeHintCard extends StatelessWidget {
  final String hint;

  const PracticeHintCard({super.key, required this.hint});

  @override
  Widget build(BuildContext context) {
    if (hint.trim().isEmpty) return const SizedBox.shrink();
    final dark = ElitePhaseHelper.isDark(context);
    final goldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      CategoryColors.eliteMasteryDark,
    );
    return Container(
      key: const Key('practice_hint_banner'),
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: CategoryColors.eliteMastery.withValues(
          alpha: dark ? 0.12 : 0.10,
        ),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: CategoryColors.eliteMastery.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lightbulb_rounded, size: 16.sp, color: goldInk),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  hint,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    color: ElitePhaseHelper.primaryInk(context),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          buildShadowingTranslateBar(
            context,
            key: ValueKey('practice_hint_translate_$hint'),
            text: hint,
            accentColor: goldInk,
          ),
        ],
      ),
    );
  }
}

/// Shared inline native-language translation bar for Accent Shadowing cards,
/// supporting translated TTS, English toggle, and budget-device TTS pre-warm.
Widget buildShadowingTranslateBar(
  BuildContext context, {
  Key? key,
  required String text,
  required Color accentColor,
}) {
  if (text.trim().isEmpty) return const SizedBox.shrink();
  return PhaseTranslateBar(
    key: key,
    originalText: text,
    accentColor: accentColor,
    label: context.tr('common.translate', fallback: 'Translate'),
    backToEnglishLabel: context.tr(
      'games.accent_shadowing_back_to_english',
      fallback: 'Back to English',
    ),
    showTranslationLabel: context.tr(
      'games.accent_shadowing_show_translation',
      fallback: 'Show translation',
    ),
    minTouchTarget: 44,
    preWarmOnTranslate: true,
    stopAudioOnToggle: true,
  );
}

/// Summary card shown after Pass 2 clears in Practice phase.
class PracticeRhythmSummaryCard extends StatelessWidget {
  final String targetPhrase;
  final String explanation;

  const PracticeRhythmSummaryCard({
    super.key,
    required this.targetPhrase,
    required this.explanation,
  });

  @override
  Widget build(BuildContext context) {
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald500,
      AppColors.emerald600,
    );
    return Padding(
      padding: EdgeInsets.only(top: 12.h),
      child: Container(
        key: const Key('practice_explanation_card'),
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          color: AppColors.emerald500.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: AppColors.emerald500.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 16.sp,
                  color: emeraldInk,
                ),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    'Well done',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: emeraldInk,
                    ),
                  ),
                ),
              ],
            ),
            if (explanation.isNotEmpty) ...[
              SizedBox(height: 6.h),
              Text(
                explanation,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  color: ElitePhaseHelper.primaryInk(context),
                  height: 1.45,
                ),
              ),
              SizedBox(height: 10.h),
              buildShadowingTranslateBar(
                context,
                key: ValueKey('practice_note_translate_$explanation'),
                text: explanation,
                accentColor: emeraldInk,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
