import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Symmetrical 2x2 draggable and tappable particle grid for Mastery Step 1.
class MasteryParticleGrid extends StatelessWidget {
  final List<String> options;
  final String correct;
  final String? selectedParticle;
  final bool hintUsed;
  final bool isAnswered;
  final bool? isCorrect;
  final Color primaryColor;
  final ValueChanged<String> onParticleSubmit;

  const MasteryParticleGrid({
    super.key,
    required this.options,
    required this.correct,
    required this.selectedParticle,
    required this.hintUsed,
    required this.isAnswered,
    required this.isCorrect,
    required this.primaryColor,
    required this.onParticleSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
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
            final isHintGlow = hintUsed && !isAnswered && upperOpt == correct;
            final isWrongPicked = isAnswered && isCorrect == false && isPicked;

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
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: border,
                    width: isHintGlow ? 1.8 : 1.2,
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
                      fontWeight: FontWeight.w700,
                      color: fg,
                      letterSpacing: 0.4,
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
    );
  }
}
