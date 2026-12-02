import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/mastery_blind_recall_input.dart';

/// Mastery Beat 1: Drag-or-tap particle into the live verb socket under clock pressure.
class MasterySocketStage extends StatelessWidget {
  final VocabularyQuest quest;
  final String? selectedParticle;
  final int comboStreak;
  final bool hintUsed;
  final bool blindRecallMode;
  final bool isAnswered;
  final bool? isCorrect;
  final Color primaryColor;
  final ValueChanged<String> onParticleSubmit;
  final VoidCallback? onToggleBlindRecall;

  const MasterySocketStage({
    super.key,
    required this.quest,
    required this.selectedParticle,
    required this.comboStreak,
    required this.hintUsed,
    this.blindRecallMode = false,
    required this.isAnswered,
    required this.isCorrect,
    required this.primaryColor,
    required this.onParticleSubmit,
    this.onToggleBlindRecall,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final verb = (quest.word ?? 'VERB').toUpperCase();
    final correct = (quest.correctAnswer ?? '').toUpperCase();
    final formalClue = quest.synonyms?.isNotEmpty == true
        ? quest.synonyms!.first
        : null;
    final sentence =
        quest.contextSentence ??
        quest.definition ??
        'Complete the phrasal verb.';
    final rawOptions = quest.options ?? const <String>[];
    final options = rawOptions.isNotEmpty
        ? rawOptions
        : (correct.isNotEmpty ? <String>[correct] : const <String>[]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Beat indicator + Combo Streak HUD
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8.w,
          runSpacing: 6.h,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Text(
                'BEAT 1/2 • PARTICLE SNAP',
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: primaryColor,
                ),
              ),
            ),
            if (comboStreak >= 2)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.amber500.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: AppColors.amber500.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  '🔥 ${comboStreak}x',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.amber200 : AppColors.amber900,
                  ),
                ),
              ).animate().scale(
                begin: const Offset(0.85, 0.85),
                duration: 180.ms,
              ),
            if (onToggleBlindRecall != null && !isAnswered)
              ScaleButton(
                debounceDuration: const Duration(milliseconds: 180),
                onTap: onToggleBlindRecall,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: blindRecallMode
                        ? primaryColor
                        : (isDark ? AppColors.slate800 : AppColors.slate100),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    blindRecallMode ? '⌨️ Type Recall' : '⌨️ Try Blind Type',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: blindRecallMode
                          ? Colors.white
                          : (isDark ? AppColors.slate200 : AppColors.slate700),
                    ),
                  ),
                ),
              ),
          ],
        ),

        if (formalClue != null && formalClue.isNotEmpty) ...[
          SizedBox(height: 8.h),
          Row(
            children: [
              Text(quest.topicEmoji ?? '🎯', style: TextStyle(fontSize: 20.sp)),
              SizedBox(width: 8.w),
              Flexible(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    'Clue: ≈ $formalClue',
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: primaryColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],

        SizedBox(height: 12.h),

        // Drop Socket Card
        DragTarget<String>(
          onAcceptWithDetails: (details) {
            if (!isAnswered) onParticleSubmit(details.data);
          },
          builder: (context, candidateData, _) {
            final isHovering = candidateData.isNotEmpty;
            final slotText = selectedParticle ?? '?';

            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: isHovering
                    ? primaryColor.withValues(alpha: 0.12)
                    : (isDark ? AppColors.slate900 : Colors.white),
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(
                  color: isHovering
                      ? primaryColor
                      : (isDark ? AppColors.slate800 : AppColors.slate200),
                  width: isHovering ? 2 : 1.3,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHighlightedSentence(
                    sentence: sentence,
                    slotText: slotText,
                    isDark: isDark,
                    accent: isHovering ? AppColors.emerald500 : primaryColor,
                  ),
                  SizedBox(height: 14.h),
                  Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(
                          alpha: isDark ? 0.16 : 0.1,
                        ),
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: isHovering
                              ? AppColors.emerald500
                              : primaryColor,
                          width: 1.6,
                        ),
                      ),
                      child: Text(
                        '$verb  +  [ $slotText ]',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w800,
                          color: isHovering
                              ? AppColors.emerald500
                              : primaryColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        SizedBox(height: 16.h),

        if (blindRecallMode)
          MasteryBlindRecallInput(
            primaryColor: primaryColor,
            enabled: !isAnswered,
            onSubmitParticle: onParticleSubmit,
            onSwitchToChips: onToggleBlindRecall ?? () {},
          )
        else ...[
          Text(
            'Drag or tap a particle into the socket',
            textAlign: TextAlign.center,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),

          SizedBox(height: 12.h),

          // 4 Draggable + Tappable Particle Keys (>=48dp height, symmetrical 2x2)
          LayoutBuilder(
            builder: (context, constraints) {
              final spacing = 10.w;
              final tileWidth = ((constraints.maxWidth - spacing) / 2).clamp(
                110.0,
                260.0,
              );
              return Wrap(
                spacing: spacing,
                runSpacing: 10.h,
                alignment: WrapAlignment.center,
                children: options.map((opt) {
                  final upperOpt = opt.toUpperCase();
                  final isPicked = selectedParticle?.toUpperCase() == upperOpt;
                  final isHintGlow =
                      hintUsed && !isAnswered && upperOpt == correct;
                  final isWrongPicked =
                      isAnswered && isCorrect == false && isPicked;

                  final Color bg;
                  final Color border;
                  final Color fg;
                  if (isWrongPicked) {
                    bg = AppColors.rose500;
                    border = AppColors.rose500;
                    fg = Colors.white;
                  } else if (isHintGlow) {
                    bg = AppColors.emerald500.withValues(alpha: 0.14);
                    border = AppColors.emerald500;
                    fg = isDark ? Colors.white : AppColors.slate900;
                  } else {
                    bg = isDark ? AppColors.slate900 : Colors.white;
                    border = primaryColor.withValues(alpha: 0.35);
                    fg = isDark ? Colors.white : AppColors.slate900;
                  }

                  final chip = ScaleButton(
                    debounceDuration: const Duration(milliseconds: 180),
                    onTap: isAnswered ? null : () => onParticleSubmit(opt),
                    child: Container(
                      width: tileWidth,
                      constraints: BoxConstraints(minHeight: 54.h),
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 12.h,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: border,
                          width: isHintGlow ? 2 : 1.4,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          upperOpt,
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w800,
                            color: fg,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                  );

                  if (isAnswered) return chip;
                  return Draggable<String>(
                    data: opt,
                    feedback: Material(
                      color: Colors.transparent,
                      child: SizedBox(
                        width: tileWidth,
                        child: Opacity(opacity: 0.92, child: chip),
                      ),
                    ),
                    childWhenDragging: Opacity(opacity: 0.35, child: chip),
                    child: chip,
                  );
                }).toList(),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildHighlightedSentence({
    required String sentence,
    required String slotText,
    required bool isDark,
    required Color accent,
  }) {
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 16.sp,
      fontWeight: FontWeight.w600,
      height: 1.45,
      color: isDark ? Colors.white : AppColors.slate900,
    );
    final idx = sentence.indexOf('___');
    if (idx < 0) {
      return Text(sentence, textAlign: TextAlign.center, style: baseStyle);
    }
    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: sentence.substring(0, idx)),
          TextSpan(
            text: '[ $slotText ]',
            style: baseStyle.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
            ),
          ),
          TextSpan(text: sentence.substring(idx + 3)),
        ],
      ),
      textAlign: TextAlign.center,
      softWrap: true,
    );
  }
}
