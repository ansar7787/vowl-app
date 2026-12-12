import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_diagnostics.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Toggle chip used inside the Flat vs. Native contrast switch.
class ContrastModeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final Color activeColor;
  final Color activeForegroundColor;

  const ContrastModeChip({
    super.key,
    required this.label,
    required this.icon,
    required this.active,
    required this.activeColor,
    this.activeForegroundColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 8.w),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16.sp,
              color: active ? activeForegroundColor : secondaryInk,
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                label,
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: active ? activeForegroundColor : secondaryInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tactile audio trigger button for Hear Flat vs. Hear Native contrast.
class AudioContrastButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final Color accentColor;
  final Color activeForegroundColor;
  final VoidCallback onTap;
  final bool reduceMotion;

  const AudioContrastButton({
    super.key,
    required this.label,
    required this.icon,
    required this.isActive,
    required this.accentColor,
    this.activeForegroundColor = Colors.white,
    required this.onTap,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final fgColor = isActive
        ? activeForegroundColor
        : (dark ? Colors.white : primaryInk);

    final btn = ScaleButton(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: isActive
                ? accentColor
                : accentColor.withValues(alpha: dark ? 0.16 : 0.10),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: accentColor.withValues(alpha: isActive ? 1.0 : 0.35),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18.sp, color: fgColor),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(
                  label,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (isActive && !reduceMotion) {
      return btn
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scale(
            begin: const Offset(1, 1),
            end: const Offset(1.015, 1.015),
            duration: 500.ms,
          );
    }
    return btn;
  }
}

/// Mouth & breath tip + linking notes card for the Learn phase.
class MouthCueNoteCard extends StatelessWidget {
  final String mouthTip;
  final List<String> linkingNotes;

  const MouthCueNoteCard({
    super.key,
    required this.mouthTip,
    required this.linkingNotes,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final categoryInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      CategoryColors.eliteMasteryDark,
    );
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald500,
      AppColors.emerald600,
    );

    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: ElitePhaseHelper.cardDecoration(
        context,
        borderAccent: CategoryColors.eliteMastery,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.record_voice_over_rounded,
                size: 16.sp,
                color: categoryInk,
              ),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  'Speaking tip',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: categoryInk,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            mouthTip,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 14.sp,
              fontWeight: FontWeight.w400,
              color: primaryInk,
              height: 1.45,
            ),
          ),
          if (linkingNotes.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: linkingNotes
                  .map(
                    (note) => Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald500.withValues(
                          alpha: dark ? 0.14 : 0.08,
                        ),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: AppColors.emerald500.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        note,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w500,
                          color: emeraldInk,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

/// Lightweight 5-bar real-time voice level visualizer driven by [soundLevel].
class ShadowVoiceLevelBars extends StatelessWidget {
  final ValueListenable<double> soundLevel;
  final bool active;
  final Color color;

  const ShadowVoiceLevelBars({
    super.key,
    required this.soundLevel,
    required this.active,
    required this.color,
  });

  static const List<double> _profile = [0.45, 0.78, 1.0, 0.78, 0.45];

  @override
  Widget build(BuildContext context) {
    if (!active) return const SizedBox.shrink();
    return RepaintBoundary(
      child: ValueListenableBuilder<double>(
        valueListenable: soundLevel,
        builder: (context, level, _) {
          final clamped = level.clamp(0.08, 1.0);
          return SizedBox(
            height: 22.h,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_profile.length, (i) {
                final h = (6.0 + (16.0 * clamped * _profile[i])).clamp(
                  6.0,
                  22.0,
                );
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 70),
                  width: 4.w,
                  height: h.h,
                  margin: EdgeInsets.symmetric(horizontal: 2.5.w),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                );
              }),
            ),
          );
        },
      ),
    );
  }
}

/// 20-bar recorded amplitude contour + delivery balance cue shown in Compare view.
class UserAcousticContourBar extends StatelessWidget {
  final AcousticContourSummary contour;
  final bool isDark;

  const UserAcousticContourBar({
    super.key,
    required this.contour,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    if (contour.bins.isEmpty) return const SizedBox.shrink();
    final muted = isDark ? AppColors.slate300 : AppColors.slate600;
    final status = contour.pauseCount > 0
        ? '${contour.pauseCount} pause(s) — keep breath flowing'
        : (contour.isFlatMonotone
              ? 'Steady volume — punch key words more'
              : 'Smooth rhythm contrast');
    final barColor = contour.pauseCount > 0
        ? (isDark ? AppColors.amber400 : CategoryColors.eliteMasteryDark)
        : AppColors.emerald500;

    return Container(
      key: const Key('user_acoustic_contour'),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate800 : AppColors.slate100,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.graphic_eq_rounded, size: 14.sp, color: barColor),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  'Your voice: $status',
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: muted,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          SizedBox(
            height: 20.h,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(contour.bins.length, (i) {
                final v = contour.bins[i].clamp(0.10, 1.0);
                return Expanded(
                  child: Container(
                    height: (20 * v).h,
                    margin: EdgeInsets.symmetric(horizontal: 1.w),
                    decoration: BoxDecoration(
                      color: barColor.withValues(alpha: 0.35 + (0.65 * v)),
                      borderRadius: BorderRadius.circular(3.r),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
