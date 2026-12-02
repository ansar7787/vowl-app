import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';

/// Mastery HUD showing the live countdown timer, combo streak multiplier,
/// and bare unassisted Left/Right pole targets (zero rule scaffolding).
class MasteryPoleHeaderBar extends StatelessWidget {
  final GlobalKey<SpeedChallengeTimerState>? timerKey;
  final Color primaryColor;
  final int comboStreak;
  final int cardIndex;
  final int totalCards;
  final String leftPole;
  final String rightPole;
  final bool isInteractive;
  final VoidCallback onTimeUp;
  final ValueChanged<String> onPoleTapped;
  final bool isDark;
  final bool? audioFirst;
  final VoidCallback? onToggleAudioFirst;

  const MasteryPoleHeaderBar({
    super.key,
    required this.timerKey,
    required this.primaryColor,
    required this.comboStreak,
    required this.cardIndex,
    required this.totalCards,
    required this.leftPole,
    required this.rightPole,
    required this.isInteractive,
    required this.onTimeUp,
    required this.onPoleTapped,
    required this.isDark,
    this.audioFirst,
    this.onToggleAudioFirst,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final hasFire = comboStreak >= 2;
    final multiplier = comboStreak >= 4 ? 3 : (comboStreak >= 2 ? 2 : 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SpeedChallengeTimer(
                key: timerKey,
                durationSeconds: 16,
                primaryColor: primaryColor,
                onTimeUp: onTimeUp,
              ),
            ),
            SizedBox(width: 10.w),
            Container(
                  key: const Key('mastery_combo_badge'),
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: (hasFire ? AppColors.amber500 : primaryColor)
                        .withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(
                      ContextualUsageTokens.innerRadius,
                    ),
                    border: Border.all(
                      color: hasFire
                          ? AppColors.amber500
                          : primaryColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        hasFire
                            ? Icons.local_fire_department_rounded
                            : Icons.bolt_rounded,
                        size: 16.r,
                        color: hasFire ? AppColors.amber500 : primaryColor,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        '${multiplier}x',
                        style: ContextualUsageTokens.body(
                          hasFire
                              ? (isDark
                                    ? Colors.amber.shade200
                                    : Colors.amber.shade900)
                              : (isDark ? Colors.white : primaryColor),
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                )
                .animate(
                  key: ValueKey('combo_$comboStreak'),
                  target: hasFire && !reduceMotion ? 1 : 0,
                )
                .scale(
                  begin: const Offset(1, 1),
                  end: const Offset(1.08, 1.08),
                  duration: 180.ms,
                ),
          ],
        ),
        SizedBox(height: 12.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 6.h,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              context.tr(
                'contextual_usage_ui.card_of_total',
                args: [
                  '${(cardIndex + 1).clamp(1, totalCards)}',
                  '$totalCards',
                ],
                fallback:
                    'Question ${(cardIndex + 1).clamp(1, totalCards)} of $totalCards',
              ),
              softWrap: true,
              style: ContextualUsageTokens.label(
                ContextualUsageTokens.mutedText(isDark),
              ),
            ),
            Text(
              context.tr(
                'contextual_usage_ui.swipe_or_tap_pole',
                fallback: 'Swipe or tap an answer',
              ),
              softWrap: true,
              style: ContextualUsageTokens.label(
                ContextualUsageTokens.mutedText(isDark),
                weight: FontWeight.w500,
              ),
            ),
            if (onToggleAudioFirst != null)
              Semantics(
                button: true,
                toggled: audioFirst ?? false,
                label: context.tr(
                  'contextual_usage_ui.audio_mode',
                  fallback: 'Audio',
                ),
                child: InkWell(
                  key: const Key('mastery_audio_mode_btn'),
                  borderRadius: BorderRadius.circular(18.r),
                  onTap: onToggleAudioFirst,
                  child: Container(
                    constraints: BoxConstraints(minHeight: 44.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: (audioFirst ?? false)
                          ? primaryColor.withValues(alpha: isDark ? 0.22 : 0.12)
                          : ContextualUsageTokens.innerSurface(isDark),
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(
                        color: (audioFirst ?? false)
                            ? primaryColor
                            : ContextualUsageTokens.borderNeutral(isDark),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.headphones_rounded,
                          size: 15.r,
                          color: (audioFirst ?? false)
                              ? primaryColor
                              : ContextualUsageTokens.mutedText(isDark),
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          context.tr(
                            'contextual_usage_ui.audio_mode',
                            fallback: 'Audio',
                          ),
                          style: ContextualUsageTokens.label(
                            (audioFirst ?? false)
                                ? primaryColor
                                : ContextualUsageTokens.mutedText(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: 10.h),
        Row(
          children: [
            Expanded(
              child: _PoleButton(
                key: const Key('mastery_left_pole_btn'),
                label: '◀  $leftPole',
                accent: primaryColor,
                enabled: isInteractive,
                isDark: isDark,
                onTap: () => onPoleTapped(leftPole),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: _PoleButton(
                key: const Key('mastery_right_pole_btn'),
                label: '$rightPole  ▶',
                accent: AppColors.emerald500,
                enabled: isInteractive,
                isDark: isDark,
                onTap: () => onPoleTapped(rightPole),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PoleButton extends StatelessWidget {
  final String label;
  final Color accent;
  final bool enabled;
  final bool isDark;
  final VoidCallback onTap;

  const _PoleButton({
    super.key,
    required this.label,
    required this.accent,
    required this.enabled,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleButton(
      onTap: enabled ? onTap : () {},
      child: Semantics(
        label: context.tr(
          'contextual_usage_ui.choose_pole_a11y',
          args: [label],
          fallback: 'Choose $label',
        ),
        button: enabled,
        child: Container(
          constraints: BoxConstraints(minHeight: 48.h),
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.18 : 0.1),
            borderRadius: BorderRadius.circular(
              ContextualUsageTokens.innerRadius,
            ),
            border: Border.all(
              color: accent.withValues(alpha: 0.5),
              width: 1.4,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            textAlign: TextAlign.center,
            softWrap: true,
            style: ContextualUsageTokens.title(
              isDark ? Colors.white : AppColors.slate900,
              weight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
