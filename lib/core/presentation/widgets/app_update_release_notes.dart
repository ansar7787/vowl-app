import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Header icon, version transition pills, and scrollable release notes for [AppUpdateDialog].
class AppUpdateHeader extends StatelessWidget {
  final bool isForced;
  final String cleanCurrent;
  final String cleanLatest;
  final Color accentColor;

  const AppUpdateHeader({
    super.key,
    required this.isForced,
    required this.cleanCurrent,
    required this.cleanLatest,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: isForced ? tokens.errorContainer : tokens.brandTint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accentColor.withValues(alpha: 0.35)),
          ),
          child: Icon(
            isForced
                ? Icons.security_update_warning_rounded
                : Icons.system_update_rounded,
            color: accentColor,
            size: 26,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: tokens.border),
              ),
              child: Text(
                'v$cleanCurrent  →  v$cleanLatest',
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (isForced)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: tokens.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  context
                      .tr('update.required_badge', fallback: 'REQUIRED')
                      .toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: accentColor,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Scrollable Clean-White Swiss Bento compartment displaying release notes inside [AppUpdateDialog].
class AppUpdateReleaseNotes extends StatelessWidget {
  final String notes;

  const AppUpdateReleaseNotes({super.key, required this.notes});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final sparkleColor = context.isDark
        ? AppColors.amber400
        : AppColors.amber600;

    return VowlBentoCard(
      borderRadius: 12,
      backgroundColor: tokens.bentoCompartment,
      borderColor: tokens.border,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 15, color: sparkleColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.tr('update.whats_new', fallback: "What's New"),
                  softWrap: true,
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 136),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Text(
                notes,
                softWrap: true,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
