import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Scenario prompt card + 2-slot Split-Half Idiom Bridge for Mastery Rush.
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryInk = isDark ? Colors.white : AppColors.slate900;
    final mutedInk = isDark ? AppColors.slate300 : AppColors.slate600;
    final emeraldInk = isDark ? AppColors.emerald400 : AppColors.emerald600;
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
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: primaryColor.withValues(alpha: isDark ? 0.35 : 0.28),
                width: 1.5,
              ),
              boxShadow: isDark
                  ? const []
                  : [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.08),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Text(
              promptText,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: primaryInk,
                height: 1.4,
              ),
            ),
          ),
        SizedBox(height: 14.h),
        ShakeableWrapper(
          shakeCount: shakeCount,
          duration: const Duration(milliseconds: 220),
          offset: 4.0,
          child: AnimatedContainer(
            key: const Key('idiom_link_bridge_slots'),
            duration: reduceMotion ? Duration.zero : VowlMotion.fast,
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: isLocked
                  ? AppColors.emerald500.withValues(alpha: isDark ? 0.16 : 0.1)
                  : (isDark ? AppColors.slate900 : AppColors.slate50),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: isLocked
                    ? AppColors.emerald500
                    : primaryColor.withValues(alpha: 0.35),
                width: isLocked ? 1.8 : 1.3,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isLocked
                      ? context.tr(
                          'games.idiom_match_linked_say_aloud',
                          fallback: 'IDIOM LINKED — NOW SAY IT ALOUD',
                        )
                      : (firstHalf != null
                            ? 'NOW TAP CLOSING HALF (OR TAP 1ST SLOT TO SWAP)'
                            : 'BUILD THE IDIOM (OPENING + CLOSING)'),
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w800,
                    color: isLocked ? emeraldInk : primaryColor,
                    letterSpacing: 0.7,
                  ),
                ),
                SizedBox(height: 10.h),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stackVertically = constraints.maxWidth < 290;
                    final slot1 = _BridgeSlot(
                      key: const Key('idiom_bridge_slot_0'),
                      placeholder: 'Opening half',
                      value: firstHalf,
                      isLocked: isLocked,
                      primaryColor: primaryColor,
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
                        color: isLocked ? AppColors.emerald500 : primaryColor,
                      ),
                    );
                    final slot2 = _BridgeSlot(
                      key: const Key('idiom_bridge_slot_1'),
                      placeholder: 'Closing half',
                      value: secondHalf,
                      isLocked: isLocked,
                      primaryColor: primaryColor,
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
                    '${context.tr('games.idiom_match_in_flow', fallback: 'IN FLOW')}: "${sayItContext!.trim()}"',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: primaryInk,
                      height: 1.35,
                    ),
                  ),
                ],
                if (showInsightCard &&
                    ((visualMetaphor?.trim().isNotEmpty ?? false) ||
                        (idiomOrigin?.trim().isNotEmpty ?? false))) ...[
                  SizedBox(height: 12.h),
                  Container(
                    key: const Key('mastery_metaphor_origin_card'),
                    padding: EdgeInsets.all(11.r),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: primaryColor.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (visualMetaphor != null &&
                            visualMetaphor!.trim().isNotEmpty)
                          Text(
                            '${context.tr('games.idiom_match_picture_it', fallback: 'PICTURE IT')}: ${visualMetaphor!.trim()}',
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w600,
                              color: primaryInk,
                              height: 1.35,
                            ),
                          ),
                        if (isLocked &&
                            idiomOrigin != null &&
                            idiomOrigin!.trim().isNotEmpty) ...[
                          if (visualMetaphor != null &&
                              visualMetaphor!.trim().isNotEmpty)
                            SizedBox(height: 5.h),
                          Text(
                            '${context.tr('games.idiom_match_origin_note', fallback: 'ORIGIN NOTE')}: ${idiomOrigin!.trim()}',
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              color: mutedInk,
                              height: 1.35,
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
  final Color primaryColor;
  final VoidCallback? onTap;

  const _BridgeSlot({
    super.key,
    required this.placeholder,
    required this.value,
    required this.isLocked,
    required this.primaryColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasValue = value != null && value!.isNotEmpty;

    final box = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Container(
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: hasValue
              ? (isLocked
                    ? AppColors.emerald500.withValues(alpha: 0.16)
                    : primaryColor.withValues(alpha: 0.14))
              : (isDark ? AppColors.slate800 : Colors.white),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isLocked
                ? AppColors.emerald500
                : (hasValue
                      ? primaryColor
                      : (isDark ? AppColors.slate700 : AppColors.slate300)),
            width: hasValue ? 1.6 : 1.0,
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
                  fontSize: 14.sp,
                  fontWeight: hasValue ? FontWeight.w800 : FontWeight.w500,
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
