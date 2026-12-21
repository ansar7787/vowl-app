import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/premium_store_bottom_sheet.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Compact sticky `56dp` Clean Swiss Bento command bar for `/coins-details` (`<= 95` lines).
class CoinBentoHeader extends StatelessWidget {
  final VoidCallback onHaptic;

  const CoinBentoHeader({super.key, required this.onHaptic});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.border, width: 1.0)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: context.tr('common.back', fallback: 'Back'),
            child: Material(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  onHaptic();
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRouter.profileRoute);
                  }
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tokens.border, width: 1.0),
                  ),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 16,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: amberAccent,
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr('economy.treasury_title', fallback: 'Quest Coins'),
              softWrap: true,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: tokens.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              onHaptic();
              PremiumStoreBottomSheet.show(context: context);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tokens.border, width: 1.0),
              ),
              child: Text(
                context.tr('economy.top_up_short', fallback: '+ Packs'),
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: indigoAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
