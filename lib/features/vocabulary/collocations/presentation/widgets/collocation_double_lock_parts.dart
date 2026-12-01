import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_translatable_area.dart';

/// Top combo streak & best streak HUD for Double-Lock Pair Rush.
class CollocationComboXpHeader extends StatelessWidget {
  final String emoji;
  final int comboStreak;
  final int bestStreak;
  final int sessionXpBonus;
  final Color primaryColor;
  final bool isDark;
  final bool reduceMotion;

  const CollocationComboXpHeader({
    super.key,
    required this.emoji,
    required this.comboStreak,
    this.bestStreak = 0,
    this.sessionXpBonus = 0,
    required this.primaryColor,
    required this.isDark,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final isHot = comboStreak >= 2;
    return Wrap(
      spacing: 8.w,
      runSpacing: 6.h,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
          decoration: BoxDecoration(
            color: (isHot ? Colors.amber.shade600 : primaryColor).withValues(
              alpha: 0.14,
            ),
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(
              color: (isHot ? Colors.amber.shade600 : primaryColor).withValues(
                alpha: 0.4,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(isHot ? '🔥' : emoji, style: TextStyle(fontSize: 13.sp)),
              SizedBox(width: 6.w),
              Text(
                comboStreak > 0
                    ? context.tr(
                        'collocations_ui.combo_streak',
                        args: ['$comboStreak'],
                        fallback: 'Streak x$comboStreak',
                      )
                    : context.tr(
                        'collocations_ui.pair_rush',
                        fallback: 'Word Match',
                      ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isHot
                      ? (isDark ? Colors.amber.shade200 : Colors.amber.shade900)
                      : primaryColor,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
          decoration: BoxDecoration(
            color: AppColors.emerald500.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(
              color: AppColors.emerald500.withValues(alpha: 0.35),
            ),
          ),
          child: Text(
            context.tr(
              'collocations_ui.best_streak',
              args: ['$bestStreak'],
              fallback: 'Best x$bestStreak',
            ),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.emerald400 : AppColors.emerald600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Target sentence card with inline fusion slot for Double-Lock Pair Rush.
class CollocationFusionSentenceCard extends StatelessWidget {
  final String indexLabel;
  final Object? resetKey;
  final String rawSentence;
  final bool isActive;
  final bool isLocked;
  final String lockedPair;
  final String? selectedFirstTile;
  final Color primaryColor;
  final bool isDark;

  const CollocationFusionSentenceCard({
    super.key,
    required this.indexLabel,
    this.resetKey,
    required this.rawSentence,
    required this.isActive,
    required this.isLocked,
    required this.lockedPair,
    required this.selectedFirstTile,
    required this.primaryColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final splitToken = rawSentence.contains('___ ___') ? '___ ___' : '___';
    final parts = rawSentence.split(splitToken);
    final before = parts.isNotEmpty ? parts.first : rawSentence;
    final after = parts.length > 1 ? parts.sublist(1).join(splitToken) : '';

    final border = isLocked
        ? AppColors.emerald500
        : isActive
        ? primaryColor
        : (isDark ? AppColors.slate800 : AppColors.slate200);
    final bg = isLocked
        ? AppColors.emerald500.withValues(alpha: isDark ? 0.14 : 0.08)
        : (isDark ? AppColors.slate900 : Colors.white);
    final sentenceForTranslation = isLocked && lockedPair.trim().isNotEmpty
        ? '$before$lockedPair$after'
        : '$before...$after';

    return AnimatedScale(
      scale: isLocked ? 1.0 : (isActive ? 1.01 : 0.99),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: border,
            width: isActive || isLocked ? 1.5 : 1.2,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: primaryColor.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : const [],
        ),
        child: CollocationTranslatableArea(
          textToTranslate: sentenceForTranslation,
          resetKey: resetKey,
          primaryColor: isLocked ? AppColors.emerald600 : primaryColor,
          buttonSize: 17,
          bannerMargin: EdgeInsets.only(top: 10.h),
          builder: (context, translateAction, translatedBanner) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 26.r,
                      height: 26.r,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isLocked
                            ? AppColors.emerald500.withValues(alpha: 0.22)
                            : (isActive
                                  ? primaryColor.withValues(alpha: 0.22)
                                  : border.withValues(alpha: 0.18)),
                        shape: BoxShape.circle,
                      ),
                      child: isLocked
                          ? Icon(
                              Icons.check_rounded,
                              size: 16.r,
                              color: AppColors.emerald500,
                            )
                          : Text(
                              indexLabel,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: isActive
                                    ? primaryColor
                                    : AppColors.slate500,
                              ),
                            ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.5.sp,
                            height: 1.48,
                            fontWeight: FontWeight.w500,
                            color: isDark ? Colors.white : AppColors.slate900,
                          ),
                          children: [
                            TextSpan(text: before),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Container(
                                margin: EdgeInsets.symmetric(horizontal: 3.w),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8.w,
                                  vertical: 2.h,
                                ),
                                decoration: BoxDecoration(
                                  color: border.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8.r),
                                  border: Border.all(color: border),
                                ),
                                child: Text(
                                  isLocked
                                      ? lockedPair
                                      : (selectedFirstTile != null
                                            ? '$selectedFirstTile + ?'
                                            : '___ + ___'),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 14.5.sp,
                                    fontWeight: isLocked
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: isLocked
                                        ? AppColors.emerald500
                                        : (isActive
                                              ? primaryColor
                                              : AppColors.slate500),
                                  ),
                                ),
                              ),
                            ),
                            TextSpan(text: after),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: 6.w),
                    translateAction,
                  ],
                ),
                ?translatedBanner,
              ],
            );
          },
        ),
      ),
    );
  }
}
