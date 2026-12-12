import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_surface_style.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Scenario prompt card + 2-slot Idiom Bridge for Mastery Rush.
class IdiomLinkBridge extends StatelessWidget {
  final String instruction;
  final String question;
  final String? firstHalf;
  final String? secondHalf;
  final bool isLocked;
  final int shakeCount;
  final Color primaryColor;
  final String? visualMetaphor;
  final String? idiomOrigin;
  final String? sayItContext;
  final bool showInsightCard;
  final VoidCallback? onTapFirstSlot;

  const IdiomLinkBridge({
    super.key,
    required this.instruction,
    required this.question,
    required this.firstHalf,
    required this.secondHalf,
    required this.isLocked,
    required this.shakeCount,
    required this.primaryColor,
    this.visualMetaphor,
    this.idiomOrigin,
    this.sayItContext,
    this.showInsightCard = false,
    this.onTapFirstSlot,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final catAccent = IdiomSurfaceStyle.categoryAccent(context);
    final catTextInk = IdiomSurfaceStyle.categoryTextInk(context);
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final promptText = question.trim().isNotEmpty
        ? question.trim()
        : instruction.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (promptText.isNotEmpty)
          Container(
            key: const Key('idiom_match_prompt_card'),
            width: double.infinity,
            padding: EdgeInsets.all(16.r),
            decoration: IdiomSurfaceStyle.flatCard(
              context,
              borderColor: catAccent.withValues(alpha: isDark ? 0.38 : 0.32),
              borderWidth: 1.4,
              radius: 16,
            ),
            child: Text(
              promptText,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
                color: primaryInk,
                height: 1.42,
              ),
            ),
          ),
        SizedBox(height: 12.h),
        ShakeableWrapper(
          shakeCount: shakeCount,
          duration: const Duration(milliseconds: 220),
          offset: 4.0,
          child: AnimatedContainer(
            key: const Key('idiom_link_bridge_slots'),
            duration: reduceMotion ? Duration.zero : VowlMotion.fast,
            padding: EdgeInsets.all(14.r),
            decoration: IdiomSurfaceStyle.flatCard(
              context,
              fillColor: isLocked
                  ? AppColors.emerald500.withValues(alpha: isDark ? 0.14 : 0.08)
                  : (isDark ? AppColors.slate900 : AppColors.slate50),
              borderColor: isLocked
                  ? AppColors.emerald500
                  : catAccent.withValues(alpha: 0.4),
              borderWidth: isLocked ? 1.6 : 1.2,
              radius: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isLocked
                      ? context.tr(
                          'games.idiom_match_linked_say_aloud',
                          fallback: 'Matched — now say it aloud',
                        )
                      : (firstHalf != null
                            ? 'Now pick the second half (or tap 1st slot to clear)'
                            : 'Join the two halves'),
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: IdiomSurfaceStyle.eyebrowStyle(
                    isLocked ? emeraldInk : catTextInk,
                  ),
                ),
                SizedBox(height: 10.h),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stackVertically = constraints.maxWidth < 290;
                    final slot1 = _BridgeSlot(
                      key: const Key('idiom_bridge_slot_0'),
                      placeholder: 'First half',
                      value: firstHalf,
                      isLocked: isLocked,
                      accentColor: catAccent,
                      onTap: !isLocked && firstHalf != null
                          ? onTapFirstSlot
                          : null,
                    );
                    final connector = Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      child: Icon(
                        isLocked
                            ? Icons.check_circle_rounded
                            : Icons.link_rounded,
                        size: 20.sp,
                        color: isLocked ? AppColors.emerald500 : catTextInk,
                      ),
                    );
                    final slot2 = _BridgeSlot(
                      key: const Key('idiom_bridge_slot_1'),
                      placeholder: 'Second half',
                      value: secondHalf,
                      isLocked: isLocked,
                      accentColor: catAccent,
                    );

                    if (stackVertically) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          slot1,
                          Center(child: connector),
                          slot2,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: slot1),
                        connector,
                        Expanded(child: slot2),
                      ],
                    );
                  },
                ),
                if (isLocked &&
                    sayItContext != null &&
                    sayItContext!.trim().isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  Text(
                    '${context.tr('games.idiom_match_in_flow', fallback: 'In conversation')}: "${sayItContext!.trim()}"',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w500,
                      color: primaryInk,
                      height: 1.4,
                    ),
                  ),
                ],
                if (showInsightCard &&
                    ((visualMetaphor?.trim().isNotEmpty ?? false) ||
                        (idiomOrigin?.trim().isNotEmpty ?? false))) ...[
                  SizedBox(height: 12.h),
                  Container(
                    key: const Key('mastery_metaphor_origin_card'),
                    padding: EdgeInsets.all(12.r),
                    decoration: IdiomSurfaceStyle.flatCard(
                      context,
                      fillColor: isDark
                          ? Colors.white.withValues(alpha: 0.04)
                          : Colors.white,
                      borderColor: catAccent.withValues(alpha: 0.25),
                      radius: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (visualMetaphor != null &&
                            visualMetaphor!.trim().isNotEmpty)
                          Text(
                            '${context.tr('games.idiom_match_picture_it', fallback: 'Mental image')}: ${visualMetaphor!.trim()}',
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w500,
                              color: primaryInk,
                              height: 1.4,
                            ),
                          ),
                        if (isLocked &&
                            idiomOrigin != null &&
                            idiomOrigin!.trim().isNotEmpty) ...[
                          if (visualMetaphor != null &&
                              visualMetaphor!.trim().isNotEmpty)
                            SizedBox(height: 5.h),
                          Text(
                            '${context.tr('games.idiom_match_origin_note', fallback: 'Word history')}: ${idiomOrigin!.trim()}',
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.5.sp,
                              color: mutedInk,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BridgeSlot extends StatelessWidget {
  final String placeholder;
  final String? value;
  final bool isLocked;
  final Color accentColor;
  final VoidCallback? onTap;

  const _BridgeSlot({
    super.key,
    required this.placeholder,
    required this.value,
    required this.isLocked,
    required this.accentColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ElitePhaseHelper.isDark(context);
    final hasValue = value != null && value!.isNotEmpty;

    final box = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Container(
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: hasValue
              ? (isLocked
                    ? AppColors.emerald500.withValues(alpha: 0.14)
                    : accentColor.withValues(alpha: 0.12))
              : (isDark ? AppColors.slate800 : Colors.white),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isLocked
                ? AppColors.emerald500
                : (hasValue
                      ? accentColor
                      : (isDark ? AppColors.slate700 : AppColors.slate300)),
            width: hasValue ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                hasValue ? value! : placeholder,
                textAlign: TextAlign.center,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 14.5.sp,
                  fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                  color: hasValue
                      ? (isDark ? Colors.white : AppColors.slate900)
                      : (isDark ? AppColors.slate400 : AppColors.slate500),
                ),
              ),
            ),
            if (onTap != null && hasValue && !isLocked) ...[
              SizedBox(width: 4.w),
              Icon(
                Icons.close_rounded,
                size: 14.sp,
                color: isDark ? AppColors.slate300 : AppColors.slate600,
              ),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      button: onTap != null,
      label: hasValue ? value! : placeholder,
      child: onTap != null ? ScaleButton(onTap: onTap, child: box) : box,
    );
  }
}
