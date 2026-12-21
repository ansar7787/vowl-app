import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Inline Swiss Bento free-quota notice banner with Watch Ad & Go Pro CTAs.
class TranslateLockedBanner extends StatelessWidget {
  final VoidCallback onWatchAd;
  final VoidCallback onGoPremium;

  const TranslateLockedBanner({
    super.key,
    required this.onWatchAd,
    required this.onGoPremium,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final amber = context.isDark ? AppColors.amber400 : AppColors.amber600;

    return VowlBentoCard(
      borderRadius: 16,
      backgroundColor: amber.withValues(alpha: 0.10),
      borderColor: amber.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.lock_clock_rounded, size: 20, color: amber),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr(
                    'translation.limit_reached_title',
                    fallback: 'Daily free translations used',
                  ),
                  softWrap: true,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            context.tr(
              'translation.limit_reached_desc',
              fallback: 'Watch a short ad for bonus translations or unlock unlimited Pro.',
            ),
            softWrap: true,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: VowlBentoButton(
                  label: context.tr('translation.watch_ad', fallback: 'Watch Ad'),
                  leadingIcon: Icons.play_circle_fill_rounded,
                  minHeight: 44,
                  borderRadius: 12,
                  onTap: onWatchAd,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: VowlBentoButton(
                  label: context.tr('translation.go_pro', fallback: 'Go Pro'),
                  leadingIcon: Icons.workspace_premium_rounded,
                  backgroundColor: tokens.surface,
                  foregroundColor: tokens.textPrimary,
                  borderColor: tokens.border,
                  minHeight: 44,
                  borderRadius: 12,
                  onTap: onGoPremium,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
