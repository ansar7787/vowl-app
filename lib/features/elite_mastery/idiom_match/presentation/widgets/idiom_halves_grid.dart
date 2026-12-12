import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_surface_style.dart';

/// Responsive 2-column (1-column on extreme font scale/narrow width) grid of
/// competing idiom halves for Mastery Rush.
class IdiomHalvesGrid extends StatelessWidget {
  final List<String> halves;
  final List<int> originalIndices;
  final int? firstSelectedIdx;
  final int? secondSelectedIdx;
  final List<int> removedOriginalIndices;
  final bool isLocked;
  final Color primaryColor;
  final ValueChanged<int> onTapHalf;

  const IdiomHalvesGrid({
    super.key,
    required this.halves,
    required this.originalIndices,
    required this.firstSelectedIdx,
    required this.secondSelectedIdx,
    required this.removedOriginalIndices,
    required this.isLocked,
    required this.primaryColor,
    required this.onTapHalf,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final removedSet = removedOriginalIndices.toSet();
    final catAccent = IdiomSurfaceStyle.categoryAccent(context);
    final onSolid = IdiomSurfaceStyle.onCategorySolid(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final singleColumn = constraints.maxWidth < 290 || textScale >= 1.4;
        final spacing = 10.w;
        final tileWidth = singleColumn
            ? constraints.maxWidth
            : (constraints.maxWidth - spacing) / 2;

        return Wrap(
          spacing: spacing,
          runSpacing: 10.h,
          children: List.generate(halves.length, (i) {
            final origIdx = i < originalIndices.length ? originalIndices[i] : i;
            final isRemoved = removedSet.contains(origIdx);
            final isFirst = firstSelectedIdx == i;
            final isSecond = secondSelectedIdx == i;
            final isSelected = isFirst || isSecond;

            Widget tile = SizedBox(
              width: tileWidth,
              child: Semantics(
                button: true,
                enabled: !isLocked && !isRemoved,
                selected: isSelected,
                label: 'Idiom half: ${halves[i]}',
                child: ScaleButton(
                  key: Key('idiom_match_half_$i'),
                  debounceDuration: const Duration(milliseconds: 180),
                  onTap: (isLocked || isRemoved) ? null : () => onTapHalf(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Opacity(
                      opacity: isRemoved ? 0.35 : 1.0,
                      child: Container(
                        alignment: Alignment.center,
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 12.h,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? (isLocked
                                    ? AppColors.emerald500.withValues(
                                        alpha: isDark ? 0.2 : 0.12,
                                      )
                                    : catAccent.withValues(
                                        alpha: isDark ? 0.2 : 0.12,
                                      ))
                              : IdiomSurfaceStyle.cardBg(context),
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: isSelected
                                ? (isLocked ? AppColors.emerald500 : catAccent)
                                : (isDark
                                      ? AppColors.slate700
                                      : AppColors.slate200),
                            width: isSelected ? 1.6 : 1.1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isFirst && !isLocked) ...[
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 7.w,
                                  vertical: 2.h,
                                ),
                                margin: EdgeInsets.only(right: 6.w),
                                decoration: BoxDecoration(
                                  color: catAccent,
                                  borderRadius: BorderRadius.circular(6.r),
                                ),
                                child: Text(
                                  '1st',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.5.sp,
                                    fontWeight: FontWeight.w600,
                                    color: onSolid,
                                  ),
                                ),
                              ),
                            ],
                            Flexible(
                              child: Text(
                                halves[i],
                                textAlign: TextAlign.center,
                                softWrap: true,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.slate900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );

            if (!reduceMotion) {
              tile = tile
                  .animate(key: ValueKey('half_${halves.join("|")}_$i'))
                  .fadeIn(
                    delay: Duration(milliseconds: i * 35),
                    duration: VowlMotion.fast,
                  )
                  .slideY(begin: 0.08, end: 0, duration: VowlMotion.fast);
            }
            return tile;
          }),
        );
      },
    );
  }
}
