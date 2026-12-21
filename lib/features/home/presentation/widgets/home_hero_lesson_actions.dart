import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Primary Play CTA + Map action dock inside `HomeHeroLessonCard`.
class HeroStageActionsRow extends StatelessWidget {
  final String ctaLabel;
  final bool isTollLocked;
  final Color brandIndigo;
  final VoidCallback onPrimaryTap;
  final VoidCallback onMapTap;

  const HeroStageActionsRow({
    super.key,
    required this.ctaLabel,
    required this.isTollLocked,
    required this.brandIndigo,
    required this.onPrimaryTap,
    required this.onMapTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

    final primaryButton = VowlBentoButton(
      label: ctaLabel,
      borderRadius: 10,
      backgroundColor: brandIndigo,
      foregroundColor: Colors.white,
      leadingIcon: isTollLocked ? Icons.lock_rounded : Icons.play_arrow_rounded,
      onTap: onPrimaryTap,
    );

    final mapButton = Semantics(
      button: true,
      label: context.tr('home.open_level_map', fallback: 'Open level map'),
      child: OutlinedButton.icon(
        onPressed: onMapTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          side: BorderSide(color: tokens.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          backgroundColor: tokens.surface,
          foregroundColor: tokens.textPrimary,
        ),
        icon: Icon(Icons.map_outlined, size: 17, color: tokens.textPrimary),
        label: Text(
          context.tr('home.map_short', fallback: 'Map'),
          softWrap: true,
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: tokens.textPrimary,
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 280 || textScale >= 1.45) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              primaryButton,
              const SizedBox(height: 8),
              mapButton,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: primaryButton),
            const SizedBox(width: 8),
            mapButton,
          ],
        );
      },
    );
  }
}

/// Top Clean Swiss Bento compartment bar inside `HomeHeroLessonCard` pairing
/// category dot + uppercase label left with real step/level telemetry right.
class HeroLessonMetaRow extends StatelessWidget {
  final String realmLabel;
  final Color realmDotColor;
  final String telemetryLabel;
  final Color telemetryColor;

  const HeroLessonMetaRow({
    super.key,
    required this.realmLabel,
    required this.realmDotColor,
    required this.telemetryLabel,
    required this.telemetryColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        border: Border(bottom: BorderSide(color: tokens.border, width: 1.0)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: realmDotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    realmLabel,
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.65,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              telemetryLabel,
              softWrap: true,
              style: textTheme.labelSmall?.copyWith(
                fontSize: 10.5,
                color: telemetryColor,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.55,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
