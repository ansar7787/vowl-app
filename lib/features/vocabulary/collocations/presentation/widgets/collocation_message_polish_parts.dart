import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_translatable_area.dart';

/// Tappable inline phrase badge rendered directly inside a Practice message.
class CollocationInlinePhraseChip extends StatelessWidget {
  final String label;
  final bool isFixed;
  final bool isActive;
  final bool isDark;
  final VoidCallback onTap;

  const CollocationInlinePhraseChip({
    super.key,
    required this.label,
    required this.isFixed,
    required this.isActive,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isFixed
        ? AppColors.emerald500
        : (isActive ? Colors.amber.shade700 : AppColors.rose500);
    return Semantics(
      button: !isFixed,
      label: isFixed ? 'Fixed phrase: $label' : 'Tap to fix phrase: $label',
      child: GestureDetector(
        onTap: isFixed ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: EdgeInsets.symmetric(horizontal: 3.w, vertical: 2.h),
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.22 : 0.14),
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: color, width: isActive ? 1.8 : 1.1),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 15.sp,
              fontWeight: isFixed ? FontWeight.w700 : FontWeight.w600,
              color: isFixed
                  ? AppColors.emerald500
                  : (isDark ? Colors.white : AppColors.slate900),
            ),
          ),
        ),
      ),
    );
  }
}

/// Inline Quick-Swap choice bar for repairing the selected flawed collocation.
class CollocationQuickSwapBar extends StatelessWidget {
  final CollocationRepairTarget target;
  final String? wrongChoiceTried;
  final int shakeCount;
  final bool isDark;
  final ValueChanged<String> onChooseAnchor;

  const CollocationQuickSwapBar({
    super.key,
    required this.target,
    required this.wrongChoiceTried,
    required this.shakeCount,
    required this.isDark,
    required this.onChooseAnchor,
  });

  @override
  Widget build(BuildContext context) {
    return ShakeableWrapper(
      shakeCount: shakeCount,
      offset: 4,
      duration: const Duration(milliseconds: 280),
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: isDark ? AppColors.slate900 : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isDark ? AppColors.slate800 : AppColors.slate200,
            width: 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr(
                'collocations_ui.swap_prompt',
                args: [target.flawedPhrase],
                fallback: 'Choose the right word for "${target.flawedPhrase}"',
              ),
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.slate300 : AppColors.slate600,
              ),
            ),
            SizedBox(height: 10.h),
            Wrap(
              spacing: 10.w,
              runSpacing: 10.h,
              alignment: WrapAlignment.center,
              children: target.anchorChoices.map((choice) {
                final isWrong = wrongChoiceTried == choice;
                return Semantics(
                  button: true,
                  label: 'Choose $choice',
                  child: ScaleButton(
                    debounceDuration: const Duration(milliseconds: 120),
                    onTap: () => onChooseAnchor(choice),
                    child: Container(
                      constraints: BoxConstraints(
                        minWidth: 88.w,
                        minHeight: 48.h,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 18.w,
                        vertical: 12.h,
                      ),
                      decoration: BoxDecoration(
                        color: isWrong
                            ? AppColors.rose500.withValues(alpha: 0.14)
                            : (isDark
                                  ? AppColors.slate800
                                  : AppColors.slate100),
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: isWrong
                              ? AppColors.rose500
                              : (isDark
                                    ? AppColors.slate700
                                    : AppColors.slate300),
                          width: 1.3,
                        ),
                        boxShadow: isWrong
                            ? const []
                            : [
                                BoxShadow(
                                  color:
                                      (isDark
                                              ? AppColors.slate700
                                              : AppColors.slate300)
                                          .withValues(alpha: 0.55),
                                  offset: const Offset(0, 2),
                                  blurRadius: 0,
                                ),
                              ],
                      ),
                      child: Text(
                        choice,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w600,
                          color: isWrong
                              ? AppColors.rose500
                              : (isDark ? Colors.white : AppColors.slate900),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Inline coaching callout for Practice trap feedback and rule tips.
class CollocationCoachingBanner extends StatelessWidget {
  final String text;
  final bool isPositive;
  final bool isDark;
  final bool reduceMotion;

  const CollocationCoachingBanner({
    super.key,
    required this.text,
    required this.isPositive,
    required this.isDark,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final color = isPositive ? AppColors.emerald500 : AppColors.rose500;
    final card = Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.09),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: CollocationTranslatableArea(
        textToTranslate: text,
        primaryColor: isPositive ? AppColors.emerald600 : color,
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
                        ? Icons.check_circle_rounded
                        : Icons.info_outline_rounded,
                    color: color,
                    size: 18.r,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      text,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.sp,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                        color: isDark ? AppColors.slate100 : AppColors.slate800,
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
    );
    if (reduceMotion) return card;
    return card.animate().fadeIn(duration: 180.ms);
  }
}

/// Interactive message body supporting highlighted or blind "Spot-the-Mistake" mode.
class CollocationInteractiveMessageBody extends StatelessWidget {
  final CollocationPracticeItem item;
  final int? activeRepairIndex;
  final Set<int> spottedSlots;
  final Set<int> repairedSlots;
  final bool isDark;
  final ValueChanged<int> onSelectSlot;
  final VoidCallback? onTapNaturalSegment;

  const CollocationInteractiveMessageBody({
    super.key,
    required this.item,
    required this.activeRepairIndex,
    required this.spottedSlots,
    required this.repairedSlots,
    required this.isDark,
    required this.onSelectSlot,
    this.onTapNaturalSegment,
  });

  List<InlineSpan> _buildPlainSegments({
    required String chunk,
    required TextStyle style,
    required VoidCallback? onTap,
    Key? firstWordKey,
  }) {
    if (chunk.isEmpty) return const [];
    if (chunk.trim().isEmpty || onTap == null) {
      return [TextSpan(text: chunk)];
    }
    final matches = RegExp(r'\s*\S+\s*').allMatches(chunk).toList();
    if (matches.isEmpty) return [TextSpan(text: chunk)];
    return [
      for (int k = 0; k < matches.length; k++)
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: GestureDetector(
            key: k == 0 ? firstWordKey : null,
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Text(matches[k].group(0)!, style: style),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 16.sp,
      height: 1.55,
      fontWeight: FontWeight.w500,
      color: isDark ? Colors.white : AppColors.slate900,
    );
    final spotUnfinished =
        item.spotFirst &&
        (spottedSlots.length + repairedSlots.length < item.repairs.length ||
            spottedSlots.length < item.repairs.length);

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          for (int i = 0; i < item.repairs.length; i++) ...[
            if (spotUnfinished)
              ..._buildPlainSegments(
                chunk: item.repairs[i].prefixText,
                style: baseStyle,
                onTap: onTapNaturalSegment,
              )
            else
              TextSpan(text: item.repairs[i].prefixText),
            if (!item.spotFirst ||
                spottedSlots.contains(i) ||
                repairedSlots.contains(i))
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: CollocationInlinePhraseChip(
                  label: repairedSlots.contains(i)
                      ? item.repairs[i].polishedPhrase
                      : item.repairs[i].flawedPhrase,
                  isFixed: repairedSlots.contains(i),
                  isActive: activeRepairIndex == i,
                  isDark: isDark,
                  onTap: () => onSelectSlot(i),
                ),
              )
            else
              ..._buildPlainSegments(
                chunk: item.repairs[i].flawedPhrase,
                style: baseStyle,
                onTap: () => onSelectSlot(i),
                firstWordKey: ValueKey('unspotted_spot_$i'),
              ),
            if (spotUnfinished)
              ..._buildPlainSegments(
                chunk: item.repairs[i].suffixText,
                style: baseStyle,
                onTap: onTapNaturalSegment,
              )
            else
              TextSpan(text: item.repairs[i].suffixText),
          ],
        ],
      ),
    );
  }
}
