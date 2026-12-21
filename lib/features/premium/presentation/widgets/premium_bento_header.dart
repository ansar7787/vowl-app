import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Compact sticky 56dp Clean Swiss Bento bar for `/premium` (`<= 125` lines).
class PremiumBentoHeader extends StatelessWidget {
  final bool showRestore;
  final bool isBusy;
  final VoidCallback onRestore;
  final VoidCallback onHaptic;

  const PremiumBentoHeader({
    super.key,
    required this.showRestore,
    required this.isBusy,
    required this.onRestore,
    required this.onHaptic,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigoAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.border, width: 1.0)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Semantics(
            button: true,
            label: context.tr('common.back', fallback: 'Back'),
            child: Material(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: isBusy
                    ? null
                    : () {
                        onHaptic();
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(AppRouter.homeRoute);
                        }
                      },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tokens.border),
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
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.shieldCheck, size: 16, color: indigoAccent),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        context.tr('premium.header_title', fallback: 'Vowl Pro'),
                        softWrap: true,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: tokens.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (showRestore)
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: isBusy ? null : onRestore,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                          decoration: BoxDecoration(
                            color: tokens.bentoCompartment,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: tokens.border),
                          ),
                          child: Text(
                            context.tr('premium.restore_cta', fallback: 'Restore'),
                            softWrap: true,
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: indigoAccent,
                            ),
                          ),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: tokens.brandTint,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: indigoAccent),
                      ),
                      child: Text(
                        context.tr('premium.verified_pro_badge', fallback: 'PRO'),
                        softWrap: true,
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: indigoAccent,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
