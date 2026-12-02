import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/phrasal_translate_bar.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/practice_domino_chat_card.dart';

enum _DominoDisplayMode { situation, conversation, listenFirst }

/// Practice Mini-Game 1: Cause-and-Effect Action Domino with Situation, Conversation, and Listen modes.
class PracticeActionDominoView extends StatefulWidget {
  final ActionDominoExercise exercise;
  final String? selectedParticle;
  final bool isSolved;
  final Color primaryColor;
  final ValueChanged<DominoCandidate> onSelectCandidate;
  final ValueChanged<String>? onSpeak;

  const PracticeActionDominoView({
    super.key,
    required this.exercise,
    required this.selectedParticle,
    required this.isSolved,
    required this.primaryColor,
    required this.onSelectCandidate,
    this.onSpeak,
  });

  @override
  State<PracticeActionDominoView> createState() =>
      _PracticeActionDominoViewState();
}

class _PracticeActionDominoViewState extends State<PracticeActionDominoView> {
  _DominoDisplayMode _mode = _DominoDisplayMode.situation;

  @override
  void didUpdateWidget(covariant PracticeActionDominoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _mode = _DominoDisplayMode.situation;
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercise = widget.exercise;
    final selectedParticle = widget.selectedParticle;
    final isSolved = widget.isSolved;
    final primaryColor = widget.primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bridgeColor = isSolved ? AppColors.emerald500 : primaryColor;
    final audioPrompt = exercise.textToSpeak.isNotEmpty
        ? exercise.textToSpeak
        : exercise.trigger;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8.w,
          runSpacing: 6.h,
          alignment: WrapAlignment.end,
          children: [
            DominoModeTogglePill(
              label: 'Situation',
              icon: Icons.timeline_rounded,
              active: _mode == _DominoDisplayMode.situation,
              primaryColor: primaryColor,
              isDark: isDark,
              onTap: () => setState(() => _mode = _DominoDisplayMode.situation),
            ),
            DominoModeTogglePill(
              label: 'Conversation',
              icon: Icons.forum_rounded,
              active: _mode == _DominoDisplayMode.conversation,
              primaryColor: primaryColor,
              isDark: isDark,
              onTap: () =>
                  setState(() => _mode = _DominoDisplayMode.conversation),
            ),
            if (widget.onSpeak != null)
              DominoModeTogglePill(
                label: 'Listen',
                icon: Icons.hearing_rounded,
                active: _mode == _DominoDisplayMode.listenFirst,
                primaryColor: primaryColor,
                isDark: isDark,
                onTap: () {
                  setState(() => _mode = _DominoDisplayMode.listenFirst);
                  widget.onSpeak!(audioPrompt);
                },
              ),
          ],
        ),
        SizedBox(height: 10.h),
        if (_mode == _DominoDisplayMode.listenFirst)
          ScaleButton(
            debounceDuration: const Duration(milliseconds: 180),
            onTap: () => widget.onSpeak?.call(audioPrompt),
            child: Container(
              constraints: BoxConstraints(minHeight: 96.h),
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: isDark ? 0.14 : 0.08),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: primaryColor.withValues(alpha: 0.4),
                  width: 1.2,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.volume_up_rounded,
                    size: 28.r,
                    color: primaryColor,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    isSolved
                        ? '"$audioPrompt"'
                        : 'Tap to listen, then choose the right ending',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                ],
              ),
            ),
          )
        else if (_mode == _DominoDisplayMode.conversation)
          DominoChatScenarioCard(
            exercise: exercise,
            selectedParticle: selectedParticle,
            isSolved: isSolved,
            primaryColor: primaryColor,
            bridgeColor: bridgeColor,
            isDark: isDark,
          )
        else ...[
          // Step 1: Real-World Trigger
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: isDark ? AppColors.slate800 : AppColors.slate200,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(exercise.triggerEmoji, style: TextStyle(fontSize: 24.sp)),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Situation',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: primaryColor,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        exercise.trigger,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.5.sp,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white : AppColors.slate900,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 8.h),
          Center(
            child: Icon(
              Icons.arrow_downward_rounded,
              size: 20.r,
              color: bridgeColor,
            ),
          ),
          SizedBox(height: 8.h),

          // Step 2: Domino Action Slot
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: bridgeColor.withValues(alpha: isDark ? 0.16 : 0.1),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: bridgeColor, width: 1.5),
            ),
            child: Text(
              isSolved && selectedParticle != null
                  ? '${exercise.verb} $selectedParticle'
                  : '${exercise.verb}  +  [ ? ]',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 17.sp,
                fontWeight: FontWeight.w700,
                color: bridgeColor,
              ),
            ),
          ),

          SizedBox(height: 8.h),
          Center(
            child: Icon(
              Icons.arrow_downward_rounded,
              size: 20.r,
              color: bridgeColor,
            ),
          ),
          SizedBox(height: 8.h),

          // Step 3: Outcome
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: isSolved
                  ? AppColors.emerald500.withValues(alpha: isDark ? 0.16 : 0.09)
                  : (isDark ? AppColors.slate900 : Colors.white),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: isSolved
                    ? AppColors.emerald500
                    : (isDark ? AppColors.slate800 : AppColors.slate200),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Result',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: isSolved ? AppColors.emerald500 : AppColors.slate500,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  exercise.outcome,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.5.sp,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white : AppColors.slate900,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],

        if (_mode != _DominoDisplayMode.listenFirst || isSolved) ...[
          SizedBox(height: 10.h),
          PhrasalTranslateBar(
            originalText: '${exercise.trigger}\n${exercise.outcome}',
            accentColor: primaryColor,
            label: 'Translate situation',
          ),
        ],

        SizedBox(height: 16.h),

        // Domino Particle Switchers
        Wrap(
          spacing: 10.w,
          runSpacing: 10.h,
          alignment: WrapAlignment.center,
          children: exercise.candidates.map((cand) {
            final isPicked = selectedParticle == cand.particle;
            final Color bg;
            final Color fg;
            if (isPicked && cand.isCorrect) {
              bg = AppColors.emerald500;
              fg = Colors.white;
            } else if (isPicked && !cand.isCorrect) {
              bg = AppColors.rose500;
              fg = Colors.white;
            } else {
              bg = isDark ? AppColors.slate900 : Colors.white;
              fg = isDark ? Colors.white : AppColors.slate900;
            }

            Widget tile = ScaleButton(
              debounceDuration: const Duration(milliseconds: 180),
              onTap: isSolved ? null : () => widget.onSelectCandidate(cand),
              child: Container(
                constraints: BoxConstraints(minWidth: 100.w, minHeight: 48.h),
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: isPicked ? bg : primaryColor.withValues(alpha: 0.4),
                    width: 1.2,
                  ),
                ),
                child: Text(
                  cand.phrase,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
            );
            if (isPicked && cand.isCorrect) {
              tile = tile.animate().scale(
                end: const Offset(1.04, 1.04),
                duration: 180.ms,
              );
            }
            return tile;
          }).toList(),
        ),
      ],
    );
  }
}
