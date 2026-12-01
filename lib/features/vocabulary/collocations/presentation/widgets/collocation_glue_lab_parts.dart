import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_translatable_area.dart';

/// Sentence stage showing the live word slot inside [sentenceWithSlot].
class CollocationSentenceSlotPreview extends StatelessWidget {
  final String sentenceWithSlot;
  final String? testedWord;
  final Color slotColor;
  final bool isDark;

  const CollocationSentenceSlotPreview({
    super.key,
    required this.sentenceWithSlot,
    required this.testedWord,
    required this.slotColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final parts = sentenceWithSlot.split('___');
    final before = parts.isNotEmpty ? parts.first : sentenceWithSlot;
    final after = parts.length > 1 ? parts.sublist(1).join('___') : '';
    final slotLabel = testedWord ?? '   ?   ';

    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate950 : AppColors.slate50,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: isDark ? AppColors.slate800 : AppColors.slate200,
        ),
      ),
      child: Text.rich(
        TextSpan(
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 16.sp,
            height: 1.5,
            fontWeight: FontWeight.w500,
            color: isDark ? Colors.white : AppColors.slate900,
          ),
          children: [
            TextSpan(text: before),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: EdgeInsets.symmetric(horizontal: 4.w),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: slotColor.withValues(alpha: isDark ? 0.22 : 0.14),
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: slotColor, width: 1.3),
                ),
                child: Text(
                  slotLabel,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                    color: slotColor,
                  ),
                ),
              ),
            ),
            TextSpan(text: after),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// Animated naturalness meter from 0% to 100% for Learn-phase word testing.
class CollocationNaturalnessGauge extends StatelessWidget {
  final int score;
  final bool? lastTestNatural;
  final Color primaryColor;
  final bool isDark;
  final bool reduceMotion;

  const CollocationNaturalnessGauge({
    super.key,
    required this.score,
    required this.lastTestNatural,
    required this.primaryColor,
    required this.isDark,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final gaugeColor = lastTestNatural == true
        ? AppColors.emerald500
        : (lastTestNatural == false ? AppColors.amber500 : primaryColor);
    final label = lastTestNatural == true
        ? context.tr('collocations_ui.native_match', fallback: 'Natural match')
        : (lastTestNatural == false
              ? context.tr(
                  'collocations_ui.clunky_translation',
                  args: ['$score'],
                  fallback: "Doesn't fit ($score%)",
                )
              : context.tr(
                  'collocations_ui.naturalness_meter',
                  fallback: 'How natural it sounds',
                ));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: gaugeColor,
                ),
              ),
            ),
            Text(
              '$score%',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: gaugeColor,
              ),
            ),
          ],
        ),
        SizedBox(height: 6.h),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: score / 100.0),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(8.r),
              child: LinearProgressIndicator(
                value: value.clamp(0.0, 1.0),
                minHeight: 8.h,
                backgroundColor: isDark
                    ? AppColors.slate800
                    : AppColors.slate200,
                valueColor: AlwaysStoppedAnimation<Color>(gaugeColor),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Inline callout explaining why a candidate word is natural or clunky.
class CollocationFeedbackCallout extends StatelessWidget {
  final String message;
  final bool isPositive;
  final bool isDark;
  final bool reduceMotion;
  final String? testedWord;
  final List<String> alternativePairs;
  final ValueChanged<String>? onSpeakAlternative;

  const CollocationFeedbackCallout({
    super.key,
    required this.message,
    required this.isPositive,
    required this.isDark,
    required this.reduceMotion,
    this.testedWord,
    this.alternativePairs = const [],
    this.onSpeakAlternative,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isPositive ? AppColors.emerald500 : AppColors.amber500;
    final showAlternatives =
        !isPositive &&
        alternativePairs.isNotEmpty &&
        (testedWord?.trim().isNotEmpty ?? false);

    final box = Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CollocationTranslatableArea(
            textToTranslate: message,
            primaryColor: isPositive
                ? AppColors.emerald600
                : (isDark ? AppColors.amber400 : AppColors.amber900),
            buttonSize: 17,
            bannerMargin: EdgeInsets.only(top: 8.h),
            builder: (context, translateAction, translatedBanner) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isPositive
                            ? Icons.verified_rounded
                            : Icons.tips_and_updates_rounded,
                        color: accent,
                        size: 18.r,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          message,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            height: 1.45,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? AppColors.slate100
                                : AppColors.slate800,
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
          if (showAlternatives) ...[
            SizedBox(height: 10.h),
            Text(
              context.tr(
                'collocations_ui.pairs_instead_with',
                args: [testedWord!],
                fallback: '$testedWord usually goes with:',
              ),
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.amber200 : AppColors.amber900,
              ),
            ),
            SizedBox(height: 6.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              children: alternativePairs.map((pair) {
                return Semantics(
                  button: onSpeakAlternative != null,
                  label: 'Hear phrase $pair',
                  child: ScaleButton(
                    debounceDuration: const Duration(milliseconds: 120),
                    onTap: onSpeakAlternative != null
                        ? () => onSpeakAlternative!(pair)
                        : null,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.slate900
                            : Colors.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.volume_up_rounded,
                            size: 15.r,
                            color: accent,
                          ),
                          SizedBox(width: 5.w),
                          Text(
                            pair,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : AppColors.slate900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
    if (reduceMotion) return box;
    return box.animate().fadeIn(duration: 180.ms);
  }
}

/// Compact pill celebrating the locked two-word collocation bond.
class CollocationUnlockedBondPill extends StatelessWidget {
  final String pair;
  final bool isDark;
  final bool reduceMotion;

  const CollocationUnlockedBondPill({
    super.key,
    required this.pair,
    required this.isDark,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final pill = Center(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: AppColors.emerald500.withValues(alpha: isDark ? 0.2 : 0.12),
          borderRadius: BorderRadius.circular(999.r),
          border: Border.all(
            color: AppColors.emerald500.withValues(alpha: 0.55),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.link_rounded, color: AppColors.emerald500, size: 16.r),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                pair,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.emerald400 : AppColors.emerald600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (reduceMotion) return pill;
    return pill.animate().scale(
      begin: const Offset(0.92, 0.92),
      end: const Offset(1.0, 1.0),
      duration: 220.ms,
      curve: Curves.easeOutBack,
    );
  }
}
