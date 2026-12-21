import 'dart:io';
import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/services/in_app_purchase_service.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/premium/presentation/utils/premium_checkout_helper.dart';

/// Compact India-only 2-up Segmented Gateway Switcher (`<= 125` lines).
class PremiumPaymentMethodCard extends StatelessWidget {
  final PaymentMethod selected;
  final ValueChanged<PaymentMethod> onChanged;
  final VoidCallback onHaptic;

  const PremiumPaymentMethodCard({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.onHaptic,
  });

  @override
  Widget build(BuildContext context) {
    if (!InAppPurchaseService.isUserInIndia) return const SizedBox.shrink();

    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackCols = MediaQuery.sizeOf(context).width < 340 || scale >= 1.5;

    Widget option({
      required PaymentMethod method,
      required String title,
      required String subtitle,
      required IconData icon,
      required Color iconColor,
    }) {
      final isOn = selected == method;
      return VowlBentoCard(
        borderRadius: 12,
        backgroundColor: isOn ? tokens.brandTint : tokens.bentoCompartment,
        borderColor: isOn ? indigoAccent : tokens.border,
        borderWidth: isOn ? 1.6 : 1.0,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        onTap: () {
          if (!isOn) {
            onHaptic();
            onChanged(method);
          }
        },
        child: Row(
          children: [
            Icon(icon, size: 17, color: isOn ? indigoAccent : iconColor),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    softWrap: true,
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final isIos = Platform.isIOS;
    final razorpayTile = option(
      method: PaymentMethod.razorpay,
      title: context.tr('premium.payment_razorpay', fallback: 'UPI / Card'),
      subtitle: context.tr('premium.payment_razorpay_subtitle', fallback: 'Zero platform fee'),
      icon: Icons.account_balance_wallet_rounded,
      iconColor: indigoAccent,
    );
    final storeTile = option(
      method: PaymentMethod.googlePlay,
      title: context.tr(
        isIos ? 'premium.payment_app_store' : 'premium.payment_google_play',
        fallback: isIos ? 'App Store' : 'Google Play',
      ),
      subtitle: context.tr('premium.payment_google_play_subtitle', fallback: 'Store billing'),
      icon: isIos ? Icons.apple_rounded : Icons.play_arrow_rounded,
      iconColor: emeraldAccent,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.tr('premium.select_payment_method', fallback: 'PAYMENT METHOD'),
          softWrap: true,
          style: textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w900,
            color: tokens.textSecondary,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 8),
        if (stackCols)
          Column(children: [razorpayTile, const SizedBox(height: 8), storeTile])
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: razorpayTile),
                const SizedBox(width: 8),
                Expanded(child: storeTile),
              ],
            ),
          ),
      ],
    );
  }
}
