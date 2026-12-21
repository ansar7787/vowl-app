import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean-White Swiss Bento header bar for `/translate`.
class TranslateHeaderBar extends StatelessWidget {
  final bool isPremium;
  final int freeRemaining;
  final VoidCallback onBack;
  final VoidCallback onOpenPacks;

  const TranslateHeaderBar({
    super.key,
    required this.isPremium,
    required this.freeRemaining,
    required this.onBack,
    required this.onOpenPacks,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amber = context.isDark ? AppColors.amber400 : AppColors.amber600;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: context.tr('common.back', fallback: 'Back'),
            child: InkWell(
              onTap: onBack,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tokens.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tokens.border),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.tr('translation.title', fallback: 'Translate'),
              softWrap: true,
              style: textTheme.titleLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isPremium
                  ? amber.withValues(alpha: 0.12)
                  : indigo.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPremium
                      ? Icons.workspace_premium_rounded
                      : Icons.bolt_rounded,
                  size: 14,
                  color: amber,
                ),
                const SizedBox(width: 4),
                Text(
                  isPremium
                      ? 'PRO'
                      : context.tr(
                          'translation.free_remaining_tag',
                          fallback: '$freeRemaining free',
                          args: ['$freeRemaining'],
                        ),
                  style: textTheme.labelSmall?.copyWith(
                    color: isPremium ? amber : tokens.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: context.tr(
              'translation.downloaded_packs',
              fallback: 'Manage language packs',
            ),
            child: InkWell(
              onTap: onOpenPacks,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tokens.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tokens.border),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
