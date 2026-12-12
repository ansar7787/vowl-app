import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_learn_controller.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_surface_style.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Quick check where learners spot and cross out the unnatural wording.
class IdiomMisuseBusterCard extends StatelessWidget {
  final IdiomLearnItem item;
  final bool isBusted;
  final String? feedbackText;
  final int shakeCount;
  final bool showNudge;
  final void Function({required bool isBrokenVariant}) onTapVariant;

  const IdiomMisuseBusterCard({
    super.key,
    required this.item,
    required this.isBusted,
    required this.feedbackText,
    required this.shakeCount,
    required this.showNudge,
    required this.onTapVariant,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final catAccent = IdiomSurfaceStyle.categoryAccent(context);
    final catTextInk = IdiomSurfaceStyle.categoryTextInk(context);
    final roseInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.rose500,
      AppColors.rose700,
    );
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );

    // Deterministic order per item ID so broken phrase isn't always first or second.
    final brokenFirst = item.id.hashCode.isEven;
    final quoteLower = item.naturalQuote.toLowerCase();
    final idiomLower = item.idiom.toLowerCase();
    final canSwapSentence =
        idiomLower.isNotEmpty && quoteLower.contains(idiomLower);

    String buildLine(String variant) {
      if (!canSwapSentence) return '"$variant"';
      final idx = quoteLower.indexOf(idiomLower);
      final replaced =
          item.naturalQuote.substring(0, idx) +
          variant +
          item.naturalQuote.substring(idx + item.idiom.length);
      return '"$replaced"';
    }

    final options = brokenFirst
        ? [
            (text: buildLine(item.wrongVariant), isBroken: true),
            (text: buildLine(item.idiom), isBroken: false),
          ]
        : [
            (text: buildLine(item.idiom), isBroken: false),
            (text: buildLine(item.wrongVariant), isBroken: true),
          ];

    return ShakeableWrapper(
      shakeCount: shakeCount,
      duration: const Duration(milliseconds: 220),
      offset: 4.0,
      child: AnimatedContainer(
        key: const Key('idiom_misuse_buster_card'),
        duration: VowlMotion.shouldReduceMotion(context)
            ? Duration.zero
            : VowlMotion.fast,
        padding: EdgeInsets.all(16.r),
        decoration: IdiomSurfaceStyle.flatCard(
          context,
          borderColor: isBusted
              ? AppColors.emerald500
              : (showNudge ? catAccent : AppColors.rose500).withValues(
                  alpha: showNudge ? 0.9 : 0.4,
                ),
          borderWidth: showNudge ? 1.8 : 1.3,
          radius: 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  isBusted ? Icons.verified_rounded : Icons.rule_rounded,
                  size: 18.sp,
                  color: isBusted ? emeraldInk : catTextInk,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    isBusted
                        ? context.tr(
                            'games.idiom_match_mistake_busted',
                            fallback: 'Good catch!',
                          )
                        : context.tr(
                            'games.idiom_match_spot_broken',
                            fallback: 'Which sentence sounds off?',
                          ),
                    softWrap: true,
                    style: IdiomSurfaceStyle.eyebrowStyle(
                      isBusted ? emeraldInk : catTextInk,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            for (final opt in options) ...[
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Semantics(
                  button: true,
                  enabled: !isBusted,
                  label: opt.isBroken
                      ? 'Awkward sentence option: ${opt.text}'
                      : 'Natural sentence option: ${opt.text}',
                  child: ScaleButton(
                    key: Key(
                      opt.isBroken
                          ? 'learn_buster_broken'
                          : 'learn_buster_natural',
                    ),
                    onTap: isBusted
                        ? null
                        : () => onTapVariant(isBrokenVariant: opt.isBroken),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 12.h,
                        ),
                        decoration: BoxDecoration(
                          color: isBusted
                              ? (opt.isBroken
                                    ? AppColors.rose500.withValues(
                                        alpha: dark ? 0.14 : 0.07,
                                      )
                                    : AppColors.emerald500.withValues(
                                        alpha: dark ? 0.14 : 0.09,
                                      ))
                              : ElitePhaseHelper.subCardColor(context),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: isBusted
                                ? (opt.isBroken
                                      ? AppColors.rose500
                                      : AppColors.emerald500)
                                : ElitePhaseHelper.subCardBorderColor(context),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                opt.text,
                                softWrap: true,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 14.5.sp,
                                  fontWeight: FontWeight.w500,
                                  color: isBusted && opt.isBroken
                                      ? roseInk
                                      : primaryInk,
                                  height: 1.4,
                                  decoration: isBusted && opt.isBroken
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                            if (isBusted)
                              Icon(
                                opt.isBroken
                                    ? Icons.close_rounded
                                    : Icons.check_rounded,
                                size: 18.sp,
                                color: opt.isBroken ? roseInk : emeraldInk,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (feedbackText != null && feedbackText!.trim().isNotEmpty) ...[
              SizedBox(height: 4.h),
              Semantics(
                liveRegion: true,
                child: Container(
                  key: const Key('learn_buster_feedback'),
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: (isBusted ? AppColors.emerald500 : catAccent)
                        .withValues(alpha: dark ? 0.14 : 0.09),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        feedbackText!,
                        softWrap: true,
                        style: IdiomSurfaceStyle.bodyStyle(primaryInk),
                      ),
                      IdiomSurfaceStyle.translateBar(
                        context,
                        buttonKey: const Key('learn_buster_translate_button'),
                        toggleKey: const Key('learn_buster_translate_toggle'),
                        text: feedbackText!,
                        accentColor: isBusted ? emeraldInk : catTextInk,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
