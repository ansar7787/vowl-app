import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_practice_controller.dart';

/// Endpoint coordinates and color for a connected Bezier clue wire.
@immutable
class ClueWireSegment {
  final Offset start;
  final Offset end;
  final Color color;
  final double progress;

  const ClueWireSegment({
    required this.start,
    required this.end,
    required this.color,
    this.progress = 1.0,
  });
}

/// Paints smooth cubic Bezier curves inside the dedicated center wire gutter.
class ClueWirePainter extends CustomPainter {
  final List<ClueWireSegment> segments;

  ClueWirePainter({required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    for (final seg in segments) {
      final t = seg.progress.clamp(0.0, 1.0);
      if (t <= 0) continue;

      final paint = Paint()
        ..color = seg.color
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final midX = (seg.start.dx + seg.end.dx) / 2;
      final path = Path()
        ..moveTo(seg.start.dx, seg.start.dy)
        ..cubicTo(midX, seg.start.dy, midX, seg.end.dy, seg.end.dx, seg.end.dy);

      if (t >= 0.999) {
        canvas.drawPath(path, paint);
      } else {
        for (final metric in path.computeMetrics()) {
          canvas.drawPath(metric.extractPath(0, metric.length * t), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant ClueWirePainter oldDelegate) =>
      oldDelegate.segments != segments;
}

/// Left-column word & clue pin card for [PracticeClueWireBoard].
class ClueWireLeftPinCard extends StatelessWidget {
  final ClueWirePair pair;
  final GlobalKey pinKey;
  final Color pairColor;
  final bool isConnected;
  final bool isActive;
  final bool isDark;
  final VoidCallback onTap;

  const ClueWireLeftPinCard({
    super.key,
    required this.pair,
    required this.pinKey,
    this.pairColor = AppColors.emerald500,
    required this.isConnected,
    required this.isActive,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final border = isConnected || isActive
        ? pairColor
        : (isDark ? AppColors.slate700 : AppColors.slate200);
    final bg = isConnected
        ? pairColor.withValues(alpha: 0.12)
        : (isActive
              ? pairColor.withValues(alpha: 0.15)
              : (isDark ? AppColors.slate900 : Colors.white));

    return ScaleButton(
      debounceDuration: const Duration(milliseconds: 140),
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 62.h),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: border,
            width: isConnected || isActive ? 1.8 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pair.word,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    '"${pair.clueSpan}"',
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w500,
                      color: isDark ? AppColors.slate400 : AppColors.slate600,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 6.w),
            Container(
              key: pinKey,
              width: 12.r,
              height: 12.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isConnected || isActive ? pairColor : AppColors.slate400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Right-column meaning pin card for [PracticeClueWireBoard].
class ClueWireRightPinCard extends StatelessWidget {
  final String meaning;
  final GlobalKey pinKey;
  final Color? connectedColor;
  final bool isConnected;
  final bool hasActiveLeft;
  final bool canTap;
  final bool isDark;
  final VoidCallback onTap;

  const ClueWireRightPinCard({
    super.key,
    required this.meaning,
    required this.pinKey,
    this.connectedColor,
    required this.isConnected,
    required this.hasActiveLeft,
    required this.canTap,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeAccent = connectedColor ?? AppColors.emerald500;
    final border = isConnected
        ? activeAccent
        : (hasActiveLeft
              ? AppColors.amber500.withValues(alpha: 0.7)
              : (isDark ? AppColors.slate700 : AppColors.slate200));
    final bg = isConnected
        ? activeAccent.withValues(alpha: 0.12)
        : (isDark ? AppColors.slate900 : Colors.white);

    return ScaleButton(
      debounceDuration: const Duration(milliseconds: 140),
      onTap: canTap ? onTap : null,
      child: Container(
        constraints: BoxConstraints(minHeight: 54.h),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: border,
            width: isConnected || hasActiveLeft ? 1.8 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              key: pinKey,
              width: 12.r,
              height: 12.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isConnected
                    ? activeAccent
                    : (hasActiveLeft ? Colors.amber : AppColors.slate400),
              ),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                meaning,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AppColors.slate900,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
