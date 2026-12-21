import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';

/// Shared 2027 Clean-White Swiss Bento bottom sheet for picking a starting level
/// on `/egg-challenge` (shows starter mascots) or adjusting lesson difficulty on
/// `/hatching` (shows crisp CEFR track badges so the hatched buddy stays fixed).
class EggChallengeSkipSheet extends StatelessWidget {
  final String title;
  final String subtitle;
  final SkillTier? selectedTier;
  final bool showMascotPreviews;

  const EggChallengeSkipSheet({
    super.key,
    required this.title,
    required this.subtitle,
    this.selectedTier,
    this.showMascotPreviews = true,
  });

  static Future<SkillTier?> show(
    BuildContext context, {
    String? title,
    String? subtitle,
    SkillTier? selectedTier,
    bool showMascotPreviews = true,
  }) {
    final tokens = context.tokens;
    return showModalBottomSheet<SkillTier>(
      context: context,
      backgroundColor: tokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => EggChallengeSkipSheet(
        title: title ??
            context.tr(
              'egg_challenge.skip_sheet_title',
              fallback: 'Pick your comfort level',
            ),
        subtitle: subtitle ??
            context.tr(
              'egg_challenge.skip_sheet_subtitle',
              fallback: 'Playing the 30s check unlocks extra starter coins!',
            ),
        selectedTier: selectedTier,
        showMascotPreviews: showMascotPreviews,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.titleLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            VowlBentoCard(
              borderRadius: 16,
              padding: EdgeInsets.zero,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < SkillTier.values.length; i++) ...[
                    if (i > 0)
                      Divider(height: 1, thickness: 1, color: tokens.border),
                    _TierChoiceRow(
                      tier: SkillTier.values[i],
                      isSelected: selectedTier == SkillTier.values[i],
                      showMascotPreview: showMascotPreviews,
                      onTap: () =>
                          Navigator.of(context).pop(SkillTier.values[i]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TierChoiceRow extends StatelessWidget {
  final SkillTier tier;
  final bool isSelected;
  final bool showMascotPreview;
  final VoidCallback onTap;

  const _TierChoiceRow({
    required this.tier,
    required this.isSelected,
    required this.showMascotPreview,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final (levelTag, desc) = switch (tier) {
      SkillTier.beginner => (
        'A1',
        showMascotPreview
            ? context.tr(
                'egg_challenge.skip_beginner_desc',
                fallback: 'Start fresh with gentle everyday words',
              )
            : context.tr(
                'egg_challenge.track_beginner_desc',
                fallback: 'Starts Day-1 on Flashcards • builds core vocab',
              ),
      ),
      SkillTier.intermediate => (
        'B1',
        showMascotPreview
            ? context.tr(
                'egg_challenge.skip_intermediate_desc',
                fallback: 'Understand basics, sharpen speaking flow',
              )
            : context.tr(
                'egg_challenge.track_intermediate_desc',
                fallback: 'Starts Day-1 on Tense Mastery • sharpens grammar',
              ),
      ),
      SkillTier.advanced => (
        'C1',
        showMascotPreview
            ? context.tr(
                'egg_challenge.skip_advanced_desc',
                fallback: 'Ready for nuance, speed, and 1v1 duels',
              )
            : context.tr(
                'egg_challenge.track_advanced_desc',
                fallback: 'Starts Day-1 on Situational Response • real flow',
              ),
      ),
    };

    return InkWell(
      onTap: onTap,
      child: Container(
        color: isSelected ? tokens.brandTint.withValues(alpha: 0.45) : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            if (showMascotPreview)
              BuddyAvatar(
                buddyKey: tier.matchedMascotId,
                emotion: 'happy',
                size: 38,
              )
            else
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isSelected ? indigo : tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? indigo : tokens.border,
                    width: 1.0,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  levelTag,
                  style: textTheme.labelMedium?.copyWith(
                    color: isSelected ? Colors.white : indigo,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('tiers.${tier.id}', fallback: tier.displayLabel),
                    softWrap: true,
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    desc,
                    softWrap: true,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.chevron_right_rounded,
              size: 20,
              color: isSelected ? indigo : tokens.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
