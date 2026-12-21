import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Compact sticky 56dp Clean Swiss Bento header for `/trophy-room` (`<= 95` lines).
class TrophyBentoHeader extends StatelessWidget {
  final int earnedCount;
  final int totalCount;
  final VoidCallback onHaptic;

  const TrophyBentoHeader({
    super.key,
    required this.earnedCount,
    required this.totalCount,
    required this.onHaptic,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigoAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = context.isDark ? AppColors.amber400 : AppColors.amber600;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.border)),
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
                onTap: () {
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
                  child: Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: tokens.textPrimary),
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
                    Icon(Icons.emoji_events_rounded, size: 17, color: amberAccent),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        context.tr('profile.trophy_room', fallback: 'Trophy Room'),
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: tokens.brandTint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: indigoAccent),
                  ),
                  child: Text(
                    '$earnedCount / $totalCount',
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: indigoAccent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
