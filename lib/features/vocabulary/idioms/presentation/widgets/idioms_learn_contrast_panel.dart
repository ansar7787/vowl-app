import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Visual 2-panel contrast illustration comparing literal vs real meaning in Beat 1.
class IdiomsLearnContrastPanel extends StatelessWidget {
  final String visualMotif;
  final String literalText;
  final String realHint;
  final Color primaryColor;
  final bool isDark;

  const IdiomsLearnContrastPanel({
    super.key,
    required this.visualMotif,
    required this.literalText,
    required this.realHint,
    required this.primaryColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final literalIcon = _resolveLiteralIcon(visualMotif);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _ContrastSceneBox(
              label: 'Words alone',
              caption: literalText,
              icon: literalIcon,
              accent: AppColors.amber500,
              textColor: isDark ? AppColors.amber200 : AppColors.amber900,
              dashed: true,
              isDark: isDark,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: _ContrastSceneBox(
              label: 'Real intent',
              caption: realHint,
              icon: Icons.forum_rounded,
              accent: primaryColor,
              textColor: isDark ? AppColors.slate100 : AppColors.slate800,
              dashed: false,
              isDark: isDark,
            ),
          ),
        ],
      ),
    );
  }

  static IconData _resolveLiteralIcon(String motif) {
    final key = motif.toLowerCase();
    if (key.contains('dessert') || key.contains('cake')) {
      return Icons.cake_rounded;
    }
    if (key.contains('weather') || key.contains('rain')) {
      return Icons.thunderstorm_rounded;
    }
    if (key.contains('sleep') || key.contains('bed')) {
      return Icons.bedtime_rounded;
    }
    if (key.contains('stage')) return Icons.theater_comedy_rounded;
    if (key.contains('moon')) return Icons.nights_stay_rounded;
    if (key.contains('money')) return Icons.payments_rounded;
    if (key.contains('secret')) return Icons.coffee_rounded;
    if (key.contains('travel') || key.contains('road')) {
      return Icons.directions_car_rounded;
    }
    if (key.contains('clock') || key.contains('time')) {
      return Icons.schedule_rounded;
    }
    if (key.contains('boat')) return Icons.sailing_rounded;
    if (key.contains('focus') || key.contains('eye')) {
      return Icons.visibility_rounded;
    }
    if (key.contains('calendar')) return Icons.event_available_rounded;
    if (key.contains('decision')) return Icons.fork_right_rounded;
    if (key.contains('calm')) return Icons.spa_rounded;
    return Icons.auto_stories_rounded;
  }
}

class _ContrastSceneBox extends StatelessWidget {
  final String label;
  final String caption;
  final IconData icon;
  final Color accent;
  final Color textColor;
  final bool dashed;
  final bool isDark;

  const _ContrastSceneBox({
    required this.label,
    required this.caption,
    required this.icon,
    required this.accent,
    required this.textColor,
    required this.dashed,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SceneFramePainter(
        color: accent.withValues(alpha: dashed ? 0.45 : 0.35),
        dashed: dashed,
      ),
      child: Container(
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: isDark ? 0.12 : 0.07),
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30.r,
                  height: 30.r,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(9.r),
                  ),
                  child: Icon(icon, size: 17.r, color: accent),
                ),
                SizedBox(width: 8.w),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              caption,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w500,
                height: 1.35,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SceneFramePainter extends CustomPainter {
  final Color color;
  final bool dashed;

  const _SceneFramePainter({required this.color, required this.dashed});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(14),
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    if (!dashed) {
      canvas.drawRRect(rect, paint);
      return;
    }

    const dash = 5.0;
    const gap = 4.0;
    final path = Path()..addRRect(rect);
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = (dist + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SceneFramePainter old) =>
      old.color != color || old.dashed != dashed;
}
