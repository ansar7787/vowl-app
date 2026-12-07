import 'package:vowl/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/premium/domain/entities/subscription_plan.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

/// Selectable tier card displaying subscription duration, discount badges, and localized pricing.
class PremiumPlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isSelected;
  final VoidCallback onTap;

  /// When Google Play is the selected payment method, pass the localized
  /// `ProductDetails.price` string (e.g. "\$1.99", "€1.79") to override
  /// the INR price from Firestore. Null means use the default INR price.
  final String? googlePlayPrice;

  const PremiumPlanCard({
    super.key,
    required this.plan,
    required this.isSelected,
    required this.onTap,
    this.googlePlayPrice,
  });

  static Color _resolveTagBackground(Color accent) {
    if (accent.computeLuminance() <= 0.24) return accent;
    for (var t = 0.14; t <= 0.72; t += 0.08) {
      final candidate = Color.lerp(accent, Colors.black, t)!;
      if (candidate.computeLuminance() <= 0.24) return candidate;
    }
    return Color.lerp(accent, Colors.black, 0.72)!;
  }

  static Color _resolveReadableTextAccent(
    Color accent, {
    required bool isDark,
  }) {
    if (isDark || accent.computeLuminance() <= 0.22) return accent;
    for (var t = 0.14; t <= 0.60; t += 0.08) {
      final candidate = Color.lerp(accent, Colors.black, t)!;
      if (candidate.computeLuminance() <= 0.22) return candidate;
    }
    return AppColors.slate900;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = plan.getColorFromHex();
    final textAccent = _resolveReadableTextAccent(accentColor, isDark: isDark);
    final tagBackgroundColor = _resolveTagBackground(accentColor);
    const tagForegroundColor = Colors.white;
    final isGooglePlay = googlePlayPrice != null;

    final currencyFormat = NumberFormat.simpleCurrency(
      locale: Localizations.localeOf(context).toString(),
      name: plan.currency,
      decimalDigits: 0,
    );

    // When Google Play is selected, these INR-based calculations don't apply
    // since Play Console has its own pricing per country.
    final pricePerDay = plan.days > 0 ? plan.price / plan.days : plan.price;
    final pricePerDayFormatted = NumberFormat.simpleCurrency(
      locale: Localizations.localeOf(context).toString(),
      name: plan.currency,
      decimalDigits: pricePerDay < 10 ? 1 : 0,
    ).format(pricePerDay);
    final savingsPercent = plan.oldPrice > plan.price && plan.oldPrice > 0
        ? ((plan.oldPrice - plan.price) / plan.oldPrice * 100).round()
        : 0;

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${plan.name}, ${isGooglePlay ? googlePlayPrice! : currencyFormat.format(plan.price)}, '
          '${context.tr('premium.days_of_elite_access', fallback: 'Days of Elite Access', args: ['${plan.days}'])}',
      child: GestureDetector(
        onTap: onTap,
        child: Builder(
          builder: (context) {
            final cardContent = Container(
              margin: EdgeInsets.only(bottom: 16.h),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: 300.ms,
                    curve: Curves.easeOutQuart,
                    padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 20.h),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (isDark
                                ? accentColor.withValues(alpha: 0.1)
                                : accentColor.withValues(alpha: 0.05))
                          : (isDark ? const Color(0x08FFFFFF) : Colors.white),
                      borderRadius: BorderRadius.circular(24.r),
                      border: Border.all(
                        color: isSelected
                            ? accentColor
                            : (isDark
                                  ? const Color(0x1AFFFFFF)
                                  : const Color(0x0A000000)),
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: accentColor.withValues(alpha: 0.25),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ]
                          : [
                              if (!isDark)
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                            ],
                    ),
                    child: Row(
                      children: [
                        // Radio indicator
                        Container(
                          width: 24.r,
                          height: 24.r,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? accentColor
                                  : (isDark ? Colors.white30 : Colors.black26),
                              width: isSelected ? 6.r : 2.r,
                            ),
                          ),
                        ),
                        SizedBox(width: 16.w),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  plan.name.toUpperCase(),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                              SizedBox(height: 4.h),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  context.tr(
                                    'premium.days_of_elite_access',
                                    fallback: 'Days of Elite Access',
                                    args: ['${plan.days}'],
                                  ),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    color: isDark
                                        ? Colors.white60
                                        : AppColors.slate600,
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              SizedBox(height: 2.h),
                              if (!isGooglePlay) ...[
                                Builder(
                                  builder: (context) {
                                    final hasMultiMonthBreakdown =
                                        plan.days >= 90;
                                    String breakdownSuffix = '';
                                    if (hasMultiMonthBreakdown) {
                                      final monthsCount = plan.days >= 360
                                          ? (plan.days / 30.4375).round().clamp(
                                              1,
                                              120,
                                            )
                                          : (plan.days / 30.0).round().clamp(
                                              1,
                                              120,
                                            );
                                      final perMonthFormatted = currencyFormat
                                          .format(plan.price / monthsCount);
                                      final rawPerMonth = context.tr(
                                        'premium.per_month',
                                        fallback: '/month',
                                      );
                                      final perMonthUnit =
                                          rawPerMonth.startsWith('/')
                                          ? rawPerMonth
                                          : '/$rawPerMonth';
                                      breakdownSuffix =
                                          ' • $perMonthFormatted$perMonthUnit';
                                    }
                                    return FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: Text(
                                        '$pricePerDayFormatted/${context.tr('premium.per_day', fallback: 'day')}$breakdownSuffix',
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          color: textAccent,
                                          fontSize: 11.sp,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),

                        SizedBox(width: 8.w),

                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: 120.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (!isGooglePlay)
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: Text(
                                    currencyFormat.format(plan.oldPrice),
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      color: isDark
                                          ? AppColors.slate400
                                          : AppColors.slate600,
                                      fontSize: 14.sp,
                                      decoration: TextDecoration.lineThrough,
                                      decorationColor: isDark
                                          ? AppColors.slate400
                                          : AppColors.slate600,
                                    ),
                                  ),
                                ),
                              if (!isGooglePlay) SizedBox(height: 2.h),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerEnd,
                                child: Text(
                                  isGooglePlay
                                      ? googlePlayPrice!
                                      : currencyFormat.format(plan.price),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    color: isDark ? Colors.white : Colors.black,
                                    fontSize: 24.sp,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                              ),
                              if (!isGooglePlay && savingsPercent > 0) ...[
                                SizedBox(height: 4.h),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6.w,
                                    vertical: 2.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF10B981,
                                    ).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6.r),
                                  ),
                                  child: Text(
                                    '${context.tr('premium.save', fallback: 'Save')} $savingsPercent%',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      color: isDark
                                          ? AppColors.emerald400
                                          : const Color(0xFF047857),
                                      fontSize: 9.sp,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // The gorgeous floating tag at the top right
                  if (plan.tag.isNotEmpty)
                    PositionedDirectional(
                      top: -12.h,
                      end: 20.w,
                      child: Builder(
                        builder: (context) {
                          final tagWidget = Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 6.h,
                            ),
                            decoration: BoxDecoration(
                              color: tagBackgroundColor,
                              borderRadius: BorderRadius.circular(20.r),
                              boxShadow: [
                                BoxShadow(
                                  color: tagBackgroundColor.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                plan.tag,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  color: tagForegroundColor,
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                ),
                              ),
                            ),
                          );
                          return VowlMotion.shouldReduceMotion(context)
                              ? tagWidget
                              : tagWidget
                                    .animate(target: isSelected ? 1 : 0)
                                    .scale(
                                      begin: const Offset(0.9, 0.9),
                                      end: const Offset(1.1, 1.1),
                                      duration: 300.ms,
                                      curve: Curves.elasticOut,
                                    );
                        },
                      ),
                    ),
                ],
              ),
            );

            return VowlMotion.shouldReduceMotion(context)
                ? cardContent
                : cardContent
                      .animate(target: isSelected ? 1 : 0)
                      .scale(
                        begin: const Offset(1, 1),
                        end: const Offset(1.02, 1.02),
                      );
          },
        ),
      ),
    );
  }
}
