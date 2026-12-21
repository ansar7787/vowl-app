import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_game_status.dart';

/// Shows the Clean Swiss Bento Unlock Guidance bottom sheet for a locked game
/// or Mix Duel mode.
Future<void> showMasteryDuelUnlockSheet({
  required BuildContext context,
  required String title,
  required String description,
  required IconData icon,
  required Color accentColor,
  required GameSubtype? targetGame,
  required String ctaLabel,
  required VoidCallback onOpenGameLevels,
  String? progressText,
}) {
  final tokens = context.tokens;
  final textTheme = Theme.of(context).textTheme;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: tokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) {
      final maxHeight = MediaQuery.sizeOf(sheetCtx).height * 0.85;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(color: tokens.border, borderRadius: BorderRadius.circular(999)),
                ),
                const SizedBox(height: 14),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
                      child: Icon(icon, size: 26, color: accentColor),
                    ),
                    Positioned(
                      right: -4,
                      bottom: -4,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(color: tokens.surface, shape: BoxShape.circle, border: Border.all(color: tokens.border)),
                        child: Icon(LucideIcons.lock, size: 11, color: tokens.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(title, textAlign: TextAlign.center, softWrap: true, style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary)),
                const SizedBox(height: 6),
                Text(description, textAlign: TextAlign.center, softWrap: true, style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary, height: 1.35)),
                if (progressText != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                    child: Text(progressText, style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800, color: accentColor, fontFeatures: const [FontFeature.tabularFigures()])),
                  ),
                ],
                const SizedBox(height: 18),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: VowlBentoButton(
                          label: context.tr('common.close', fallback: 'Close'),
                          minHeight: 46,
                          backgroundColor: tokens.bentoCompartment,
                          foregroundColor: tokens.textPrimary,
                          borderColor: tokens.border,
                          onTap: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ),
                      if (targetGame != null) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: VowlBentoButton(
                            label: ctaLabel,
                            minHeight: 46,
                            backgroundColor: accentColor,
                            foregroundColor: Colors.white,
                            onTap: () {
                              Navigator.of(sheetCtx).pop();
                              onOpenGameLevels();
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Shows the Clean Swiss Bento completed-level section picker for a multi-tier
/// unlocked Mastery Duel game.
Future<void> showMasteryDuelSectionPickerSheet({
  required BuildContext context,
  required String title,
  required MasteryDuelGameStatus status,
  required Color accentColor,
  required VoidCallback onLaunchAllCompleted,
  required void Function(MasteryDuelTier tier) onLaunchTier,
}) {
  final tokens = context.tokens;
  final textTheme = Theme.of(context).textTheme;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: tokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              context.tr(
                'mastery_duel.choose_section',
                args: [title],
                fallback: '$title · Choose Section',
              ),
              softWrap: true,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            VowlBentoCard(
              onTap: () {
                Navigator.of(sheetCtx).pop();
                onLaunchAllCompleted();
              },
              borderRadius: 14,
              backgroundColor: accentColor.withValues(alpha: 0.12),
              borderColor: accentColor,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(LucideIcons.shuffle, color: accentColor, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.tr(
                        'mastery_duel.all_completed_levels',
                        args: ['${status.completedLevels.length}'],
                        fallback:
                            'All Completed Levels (${status.completedLevels.length})',
                      ),
                      softWrap: true,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Icon(Icons.play_arrow_rounded, color: accentColor),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (int i = 0; i < status.tiers.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              VowlBentoCard(
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  onLaunchTier(status.tiers[i]);
                },
                borderRadius: 14,
                backgroundColor: tokens.bentoCompartment,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        status.tiers[i].label,
                        softWrap: true,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      context.tr(
                        'mastery_duel.tier_done',
                        args: ['${status.tiers[i].completedLevels.length}'],
                        fallback:
                            '${status.tiers[i].completedLevels.length}/10 done',
                      ),
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: tokens.textSecondary,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
