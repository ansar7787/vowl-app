import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean Swiss Bento priority alert module used by [HomePriorityBanner].
///
/// Uses a `40×40 r=11` `tokens.bentoCompartment` icon cell, `1.0px tokens.border`,
/// a crisp `tokens.bentoCompartment` footer bar when stacked, and Indigo +
/// pure-white CTA text across Light, Dark, and Midnight themes.
class HomeActionBannerCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String? eyebrow;
  final String title;
  final String subtitle;
  final Widget? subtitleContent;
  final String ctaLabel;
  final VoidCallback onTap;
  final VoidCallback? onDismiss;

  const HomeActionBannerCard({
    super.key,
    required this.icon,
    required this.accentColor,
    this.eyebrow,
    required this.title,
    required this.subtitle,
    this.subtitleContent,
    required this.ctaLabel,
    required this.onTap,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final buttonBg = isDark ? AppColors.indigo500 : AppColors.indigo600;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: VowlBentoCard(
        backgroundColor: tokens.surface,
        borderColor: tokens.border,
        borderRadius: 16,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final stackAction =
                onDismiss != null ||
                constraints.maxWidth < 310 ||
                scale >= 1.35;

            final iconBox = Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tokens.border, width: 1.0),
              ),
              child: Icon(icon, color: accentColor, size: 18),
            );

            final textBlock = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (eyebrow != null && eyebrow!.trim().isNotEmpty) ...[
                  Text(
                    eyebrow!.toUpperCase(),
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: accentColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  title,
                  softWrap: true,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    height: 1.2,
                    color: tokens.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 3),
                subtitleContent ??
                    Text(
                      subtitle,
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        height: 1.35,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
              ],
            );

            final ctaButton = VowlBentoButton(
              label: ctaLabel,
              expandWidth: stackAction,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              borderRadius: 10,
              backgroundColor: buttonBg,
              foregroundColor: Colors.white,
              onTap: onTap,
            );

            final dismissBtn = onDismiss == null
                ? null
                : Semantics(
                    button: true,
                    label: context.tr('common.close', fallback: 'Close'),
                    child: Material(
                      color: tokens.bentoCompartment,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                        side: BorderSide(color: tokens.border, width: 1.0),
                      ),
                      child: InkWell(
                        onTap: onDismiss,
                        borderRadius: BorderRadius.circular(9),
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: ExcludeSemantics(
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );

            if (stackAction) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        iconBox,
                        const SizedBox(width: 12),
                        Expanded(child: textBlock),
                        if (dismissBtn != null) ...[
                          const SizedBox(width: 8),
                          dismissBtn,
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    decoration: BoxDecoration(
                      color: tokens.bentoCompartment,
                      border: Border(
                        top: BorderSide(color: tokens.border, width: 1.0),
                      ),
                    ),
                    child: ctaButton,
                  ),
                ],
              );
            }

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  iconBox,
                  const SizedBox(width: 12),
                  Expanded(child: textBlock),
                  const SizedBox(width: 12),
                  ctaButton,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
