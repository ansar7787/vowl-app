import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/premium/domain/entities/subscription_plan.dart';
import 'package:vowl/features/premium/presentation/utils/premium_checkout_helper.dart';

/// Clean Swiss Bento subscription duration card with inline WCAG badges and tabular math (`<= 195` lines).
class PremiumPlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isSelected;
  final VoidCallback onTap;
  final String? googlePlayPrice;

  const PremiumPlanCard({
    super.key,
    required this.plan,
    required this.isSelected,
    required this.onTap,
    this.googlePlayPrice,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    final planAccent = plan.getColorFromHex();
    final readableAccent = PremiumCheckoutHelper.resolveReadableAccent(planAccent, isDark: isDark);
    final tagBg = PremiumCheckoutHelper.resolvePillBackground(planAccent);
    final isGooglePlay = googlePlayPrice != null;

    final formattedPrice = isGooglePlay
        ? googlePlayPrice!
        : PremiumCheckoutHelper.formatCurrency(
            context,
            amount: plan.price,
            currency: plan.currency,
          );
    final pricePerDay = plan.days > 0 ? plan.price / plan.days : plan.price;
    final perDayStr = PremiumCheckoutHelper.formatCurrency(
      context,
      amount: pricePerDay,
      currency: plan.currency,
      decimalDigits: pricePerDay < 10 ? 1 : 0,
    );
    final perMonthAmount = plan.days >= 30 ? (plan.price / (plan.days / 30.0)) : plan.price;
    final perMonthStr = PremiumCheckoutHelper.formatCurrency(
      context,
      amount: perMonthAmount,
      currency: plan.currency,
    );
    final savings = plan.oldPrice > plan.price && plan.oldPrice > 0
        ? ((plan.oldPrice - plan.price) / plan.oldPrice * 100).round()
        : 0;
    final hasTag = plan.tag.trim().isNotEmpty;
    final compact = MediaQuery.sizeOf(context).width < 340 || (MediaQuery.textScalerOf(context).scale(14) / 14) >= 1.5;

    final radioDot = Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected ? indigoAccent : Colors.transparent,
        border: Border.all(
          color: isSelected ? indigoAccent : tokens.textDisabled,
          width: isSelected ? 0 : 1.8,
        ),
      ),
      child: isSelected ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
    );

    final infoCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              plan.name,
              softWrap: true,
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary),
            ),
            if (hasTag)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(color: tagBg, borderRadius: BorderRadius.circular(5)),
                child: Text(
                  plan.tag,
                  style: textTheme.labelSmall?.copyWith(fontSize: 9.5, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.4),
                ),
              ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          isGooglePlay
              ? context.tr('premium.days_of_elite_access', args: ['${plan.days}'], fallback: '${plan.days} days access')
              : (plan.days >= 60 ? '${plan.days}d · $perMonthStr/month · $perDayStr/day' : '${plan.days}d · $perDayStr/day'),
          softWrap: true,
          style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );

    final priceBlock = Column(
      crossAxisAlignment: compact ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          formattedPrice,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
            color: isSelected ? indigoAccent : tokens.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (!isGooglePlay && savings > 0) ...[
          const SizedBox(height: 2),
          Wrap(
            spacing: 4,
            children: [
              Text(
                PremiumCheckoutHelper.formatCurrency(context, amount: plan.oldPrice, currency: plan.currency),
                style: textTheme.labelSmall?.copyWith(color: tokens.textDisabled, decoration: TextDecoration.lineThrough, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
              Text(
                '-$savings%',
                style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: hasTag ? readableAccent : emeraldAccent, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: VowlBentoCard(
        borderRadius: 16,
        semanticsLabel: '${plan.name}, $formattedPrice, ${plan.days} days',
        backgroundColor: isSelected ? tokens.brandTint : tokens.surface,
        borderColor: isSelected ? indigoAccent : tokens.border,
        borderWidth: isSelected ? 1.8 : 1.0,
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [radioDot, const SizedBox(width: 10), Expanded(child: infoCol)]),
                  const SizedBox(height: 8),
                  Padding(padding: const EdgeInsets.only(left: 32), child: priceBlock),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [radioDot, const SizedBox(width: 12), Expanded(child: infoCol), const SizedBox(width: 8), priceBlock],
              ),
      ),
    );
  }
}
