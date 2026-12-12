import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_learn_controller.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Interactive word-by-word X-Ray explorer + Literal Trap vs Real Meaning contrast.
class IdiomXrayTokenPanel extends StatelessWidget {
  final IdiomLearnItem item;
  final Set<int> revealedIndices;
  final int? activeIndex;
  final ValueChanged<int> onTapToken;

  const IdiomXrayTokenPanel({
    super.key,
    required this.item,
    required this.revealedIndices,
    required this.activeIndex,
    required this.onTapToken,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    final indigoInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.indigo400,
      AppColors.indigo600,
    );
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );
    final amberInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      AppColors.amber600,
    );

    final tokens = item.wordBreakdown;
    final safeActive =
        activeIndex != null && activeIndex! >= 0 && activeIndex! < tokens.length
        ? tokens[activeIndex!]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('idiom_xray_token_panel'),
          padding: EdgeInsets.all(16.r),
          decoration: ElitePhaseHelper.cardDecoration(
            context,
            borderAccent: AppColors.cyan400,
            radius: 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'TAP EACH WORD TO X-RAY',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w800,
                        color: indigoInk,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  Text(
                    revealedIndices.length >= tokens.length
                        ? 'All ${tokens.length} explored'
                        : '${revealedIndices.length}/${tokens.length}',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: emeraldInk,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: List.generate(tokens.length, (i) {
                  final isRevealed = revealedIndices.contains(i);
                  final isActive = activeIndex == i;
                  return Semantics(
                    button: true,
                    selected: isActive,
                    label: '${tokens[i].word}. ${tokens[i].role}',
                    child: ScaleButton(
                      key: Key('learn_xray_token_$i'),
                      onTap: () => onTapToken(i),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        child: AnimatedContainer(
                          duration: VowlMotion.shouldReduceMotion(context)
                              ? Duration.zero
                              : VowlMotion.fast,
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 10.h,
                          ),
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.indigo500
                                : (isRevealed
                                      ? AppColors.emerald500.withValues(
                                          alpha: dark ? 0.18 : 0.12,
                                        )
                                      : ElitePhaseHelper.subCardColor(context)),
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(
                              color: isActive
                                  ? AppColors.indigo400
                                  : (isRevealed
                                        ? AppColors.emerald500
                                        : ElitePhaseHelper.subCardBorderColor(
                                            context,
                                          )),
                              width: isActive ? 1.8 : 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tokens[i].word,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w700,
                                  color: isActive ? Colors.white : primaryInk,
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Icon(
                                isRevealed
                                    ? Icons.check_circle_rounded
                                    : Icons.search_rounded,
                                size: 15.sp,
                                color: isActive
                                    ? Colors.white
                                    : (isRevealed ? emeraldInk : indigoInk),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              if (safeActive != null) ...[
                SizedBox(height: 12.h),
                Container(
                  key: const Key('learn_xray_active_note'),
                  width: double.infinity,
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: AppColors.indigo500.withValues(
                      alpha: dark ? 0.14 : 0.08,
                    ),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: AppColors.indigo500.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        safeActive.role.toUpperCase(),
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w800,
                          color: indigoInk,
                          letterSpacing: 0.6,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        safeActive.note,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          color: primaryInk,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: 12.h),
        Container(
          padding: EdgeInsets.all(16.r),
          decoration: ElitePhaseHelper.cardDecoration(
            context,
            borderAccent: AppColors.emerald500,
            radius: 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ContrastLine(
                icon: Icons.lightbulb_rounded,
                label: 'REAL MEANING',
                body: item.realMeaning,
                accent: emeraldInk,
                bodyColor: primaryInk,
              ),
              SizedBox(height: 12.h),
              _ContrastLine(
                icon: Icons.warning_amber_rounded,
                label: 'LITERAL TRAP (NOT THIS)',
                body: item.literalTrap,
                accent: amberInk,
                bodyColor: secondaryInk,
              ),
              if (item.sayItTip.trim().isNotEmpty) ...[
                SizedBox(height: 12.h),
                _ContrastLine(
                  icon: Icons.graphic_eq_rounded,
                  label: 'HOW TO SAY IT',
                  body: item.sayItTip,
                  accent: indigoInk,
                  bodyColor: secondaryInk,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ContrastLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String body;
  final Color accent;
  final Color bodyColor;

  const _ContrastLine({
    required this.icon,
    required this.label,
    required this.body,
    required this.accent,
    required this.bodyColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 2.h),
          child: Icon(icon, size: 17.sp, color: accent),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w800,
                  color: accent,
                  letterSpacing: 0.6,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                body,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.5.sp,
                  color: bodyColor,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
