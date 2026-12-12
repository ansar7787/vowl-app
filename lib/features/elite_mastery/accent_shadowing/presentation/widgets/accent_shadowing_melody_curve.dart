import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Lightweight intonation melody curve drawn from anchor beats and sentence tone
/// (`rise`, `fall`, `fall-rise`) so learners visually follow native pitch flow.
class ShadowMelodyCurve extends StatelessWidget {
  final int wordCount;
  final Set<int> anchorIndices;
  final String intonationTone;
  final double progress;
  final Color accentColor;

  const ShadowMelodyCurve({
    super.key,
    required this.wordCount,
    required this.anchorIndices,
    required this.intonationTone,
    required this.progress,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final (toneKey, toneFallback) = switch (intonationTone) {
      'rise' => ('games.accent_shadowing_tone_rise', 'Rising Finish'),
      'fall-rise' => ('games.accent_shadowing_tone_lift', 'Lift & Settle'),
      _ => ('games.accent_shadowing_tone_fall', 'Falling Finish'),
    };
    final label = context.tr(toneKey, fallback: toneFallback);

    return Semantics(
      label: 'Intonation curve: $label',
      child: Row(
        children: [
          Icon(Icons.timeline_rounded, size: 13.sp, color: accentColor),
          SizedBox(width: 6.w),
          Expanded(
            child: SizedBox(
              height: 22.h,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _MelodyCurvePainter(
                    wordCount: wordCount,
                    anchorIndices: anchorIndices,
                    intonationTone: intonationTone,
                    progress: progress.clamp(0.0, 1.0),
                    activeColor: accentColor,
                    trackColor: dark ? AppColors.slate700 : AppColors.slate300,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _MelodyCurvePainter extends CustomPainter {
  final int wordCount;
  final Set<int> anchorIndices;
  final String intonationTone;
  final double progress;
  final Color activeColor;
  final Color trackColor;

  _MelodyCurvePainter({
    required this.wordCount,
    required this.anchorIndices,
    required this.intonationTone,
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final count = math.max(2, wordCount);
    final points = <Offset>[];
    for (int i = 0; i < count; i++) {
      final t = count == 1 ? 0.5 : i / (count - 1);
      final x = t * size.width;
      final isAnchor = anchorIndices.contains(i);
      double yNorm = isAnchor ? 0.24 : 0.64;
      if (i == count - 1) {
        yNorm = switch (intonationTone) {
          'rise' => 0.14,
          'fall-rise' => 0.36,
          _ => 0.84,
        };
      }
      points.add(Offset(x, size.height * yNorm));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, stroke(trackColor, 2.0));
    if (progress > 0.0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));
      canvas.drawPath(path, stroke(activeColor, 2.8));
      canvas.restore();
    }

    final dotPaint = Paint()..color = activeColor;
    for (final idx in anchorIndices) {
      if (idx >= 0 && idx < points.length) {
        canvas.drawCircle(points[idx], 3.0, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MelodyCurvePainter oldDelegate) {
    return oldDelegate.wordCount != wordCount ||
        oldDelegate.intonationTone != intonationTone ||
        oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.anchorIndices.length != anchorIndices.length;
  }
}

/// 1-tap surgical drill pill that plays only the unmatched link chunk clearly.
class HearMissedLinkPill extends StatelessWidget {
  final String missedChunk;
  final VoidCallback onTap;

  const HearMissedLinkPill({
    super.key,
    required this.missedChunk,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (missedChunk.trim().isEmpty) return const SizedBox.shrink();
    final goldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      CategoryColors.eliteMasteryDark,
    );

    return ScaleButton(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: CategoryColors.eliteMastery.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: CategoryColors.eliteMastery.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.hearing_rounded, size: 16.sp, color: goldInk),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(
                  '${context.tr('games.accent_shadowing_hear_missed', fallback: 'Hear missed part')}: "$missedChunk"',
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: goldInk,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 1-tap Hear & Shadow auto-handoff button with optional Headphones simultaneous toggle.
class HearAndShadowBar extends StatelessWidget {
  final ValueListenable<bool> isHeadphoneMode;
  final VoidCallback onToggleHeadphones;
  final VoidCallback? onHearAndShadow;
  final Color accentColor;

  const HearAndShadowBar({
    super.key,
    required this.isHeadphoneMode,
    required this.onToggleHeadphones,
    required this.onHearAndShadow,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: ScaleButton(
            onTap: onHearAndShadow,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 46),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: dark ? 0.16 : 0.09),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.play_circle_fill_rounded,
                      size: 18.sp,
                      color: accentColor,
                    ),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Text(
                        context.tr(
                          'games.accent_shadowing_hear_then_shadow',
                          fallback: 'Listen & Speak',
                        ),
                        softWrap: true,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          flex: 2,
          child: ValueListenableBuilder<bool>(
            valueListenable: isHeadphoneMode,
            builder: (context, headphones, _) {
              return ScaleButton(
                key: const Key('headphone_chorus_toggle'),
                onTap: onToggleHeadphones,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 46),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: headphones
                          ? AppColors.emerald500.withValues(alpha: 0.16)
                          : (dark ? AppColors.slate800 : AppColors.slate100),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: headphones
                            ? AppColors.emerald500
                            : (dark ? AppColors.slate700 : AppColors.slate300),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.headphones_rounded,
                          size: 16.sp,
                          color: headphones
                              ? AppColors.emerald500
                              : secondaryInk,
                        ),
                        SizedBox(width: 4.w),
                        Flexible(
                          child: Text(
                            context.tr(
                              headphones
                                  ? 'games.accent_shadowing_together'
                                  : 'games.accent_shadowing_echo',
                              fallback: headphones ? 'Together' : 'Echo',
                            ),
                            softWrap: true,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: headphones
                                  ? AppColors.emerald500
                                  : secondaryInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Compact step indicator dot used alongside the Practice tempo sweep bar.
class PassStepDot extends StatelessWidget {
  final bool active;
  final bool done;
  final Color color;
  final String label;

  const PassStepDot({
    super.key,
    required this.active,
    required this.done,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          done
              ? Icons.check_circle_rounded
              : (active ? Icons.circle : Icons.circle_outlined),
          size: 12.sp,
          color: active ? color : secondaryInk,
        ),
        SizedBox(width: 4.w),
        Flexible(
          child: Text(
            label,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: active ? color : secondaryInk,
            ),
          ),
        ),
      ],
    );
  }
}
