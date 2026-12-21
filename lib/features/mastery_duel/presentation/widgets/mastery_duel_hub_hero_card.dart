import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_game_status.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/duel_buddy_stage.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_hub_sheets.dart';

/// Shared navigation & modal flow actions for [MasteryDuelHubPage].
abstract final class MasteryDuelHubActions {
  static void selectionHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
    } catch (_) {}
  }

  static Future<void> openGameLevels(BuildContext context, String categoryId, GameSubtype gameType) {
    return context.push('${AppRouter.levelsRoute}?category=${Uri.encodeQueryComponent(categoryId)}&gameType=${Uri.encodeQueryComponent(gameType.name)}');
  }

  static void openLockedMixSheet(
    BuildContext context, {
    required MasteryDuelHubSnapshot snap,
    required ThemeResult catTheme,
    required String categoryId,
    required String categoryLabel,
    required VoidCallback onLevelsReturned,
  }) {
    selectionHaptic();
    final remaining = (MasteryDuelRepository.minQuestionsPerDuel - snap.totalCompletedLevels)
        .clamp(1, MasteryDuelRepository.minQuestionsPerDuel);
    final nextGame =
        snap.games.where((g) => !g.isUnlocked).firstOrNull?.gameType ??
        snap.games.firstOrNull?.gameType;
    final nextTitle = nextGame != null
        ? LevelThemeHelper.getTheme(nextGame.name, isDark: context.isDark).title
        : categoryLabel;
    final accent = CategoryColors.accessibleAccent(catTheme.primaryColor, isDark: context.isDark);
    showMasteryDuelUnlockSheet(
      context: context,
      title: context.tr('mastery_duel.unlock_mix_title', args: [categoryLabel], fallback: 'Unlock All $categoryLabel Mix'),
      description: context.tr('mastery_duel.unlock_mix_desc', args: ['$remaining', categoryLabel], fallback: 'Complete $remaining more $categoryLabel level(s) in any game to unlock Mix Duels.'),
      icon: catTheme.icon,
      accentColor: accent,
      targetGame: nextGame,
      ctaLabel: context.tr('mastery_duel.go_to_game_btn', args: [nextTitle], fallback: 'Play $nextTitle'),
      onOpenGameLevels: () { if (nextGame != null) openGameLevels(context, categoryId, nextGame).then((_) => onLevelsReturned()); },
      progressText: context.tr('mastery_duel.mix_progress', args: ['${snap.totalCompletedLevels}', '${MasteryDuelRepository.minQuestionsPerDuel}'], fallback: '${snap.totalCompletedLevels}/${MasteryDuelRepository.minQuestionsPerDuel} completed'),
    );
  }

  static void handleGameTap(
    BuildContext context, {
    required MasteryDuelGameStatus status,
    required String title,
    required String categoryId,
    required VoidCallback onLevelsReturned,
    required void Function({required String gameTitle, GameSubtype? gameType, MasteryDuelTier? tier}) onLaunchDuel,
  }) {
    selectionHaptic();
    final gameTheme = LevelThemeHelper.getTheme(status.gameType.name, isDark: context.isDark);
    if (!status.isUnlocked) {
      showMasteryDuelUnlockSheet(
        context: context,
        title: context.tr('mastery_duel.unlock_game_title', args: [title], fallback: 'Unlock $title Duel'),
        description: context.tr('mastery_duel.unlock_game_desc', args: [title, VowlAssets.opponentDefaultName], fallback: 'Complete Level 1 of $title to unlock 1v1 duels against ${VowlAssets.opponentDefaultName}.'),
        icon: gameTheme.icon,
        accentColor: gameTheme.primaryColor,
        targetGame: status.gameType,
        ctaLabel: context.tr('mastery_duel.start_level_1_btn', fallback: 'Go to Level 1'),
        onOpenGameLevels: () => openGameLevels(context, categoryId, status.gameType).then((_) => onLevelsReturned()),
      );
      return;
    }
    if (status.tiers.length <= 1) {
      onLaunchDuel(gameTitle: title, gameType: status.gameType, tier: status.tiers.firstOrNull);
      return;
    }
    showMasteryDuelSectionPickerSheet(
      context: context,
      title: title,
      status: status,
      accentColor: gameTheme.primaryColor,
      onLaunchAllCompleted: () => onLaunchDuel(gameTitle: context.tr('mastery_duel.all_completed_title', args: [title], fallback: '$title (All Completed)'), gameType: status.gameType),
      onLaunchTier: (tier) => onLaunchDuel(gameTitle: '$title (${tier.label})', gameType: status.gameType, tier: tier),
    );
  }
}

/// Clean Swiss Bento Hero Mix Duel card displaying live Buddy vs Revo stage.
class MasteryDuelHubHeroCard extends StatelessWidget {
  final MasteryDuelHubSnapshot snap;
  final ThemeResult catTheme;
  final String categoryLabel;
  final VoidCallback onTap;

  const MasteryDuelHubHeroCard({
    super.key,
    required this.snap,
    required this.catTheme,
    required this.categoryLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final accent = CategoryColors.accessibleAccent(catTheme.primaryColor, isDark: isDark);
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final user = context.select<AuthBloc, UserEntity?>((b) => b.state.user);
    final userBuddyKey = VowlAssets.resolveMascotKey(user?.vowlMascot);
    final userBuddyName = VowlAssets.resolveBuddyDisplayName(
      user?.vowlMascot,
      customNickname: user?.getBuddyNickname(),
      context: context,
    );
    final equipped = user?.effectiveEquippedAccessories ?? const <AccessorySlot, String>{};

    return VowlBentoCard(
      onTap: onTap,
      borderRadius: 18,
      borderColor: snap.mixUnlocked ? accent.withValues(alpha: 0.45) : tokens.border,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: snap.mixUnlocked ? accent.withValues(alpha: 0.14) : tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(snap.mixUnlocked ? catTheme.icon : Icons.lock_outline_rounded, size: 16, color: snap.mixUnlocked ? accent : tokens.textDisabled),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          context.tr('mastery_duel.all_category_mix', args: [categoryLabel], fallback: 'All $categoryLabel Mix'),
                          softWrap: true,
                          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                        ),
                        if (snap.mixHasCrown) Icon(Icons.emoji_events_rounded, size: 15, color: goldAccent),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      snap.mixUnlocked
                          ? context.tr('mastery_duel.mix_desc_unlocked', fallback: 'Shuffles all unlocked games')
                          : context.tr(
                              'mastery_duel.mix_desc_locked',
                              args: ['${MasteryDuelRepository.minQuestionsPerDuel}'],
                              fallback: 'Complete ${MasteryDuelRepository.minQuestionsPerDuel} levels total to unlock',
                            ),
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: tokens.rewardContainer, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const VowlCoinIcon(size: 12),
                    const SizedBox(width: 4),
                    Text(
                      '+${MasteryDuelRepository.winCoinReward}',
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: goldAccent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DuelBuddyStage(
            userBuddyKey: userBuddyKey,
            userBuddyName: userBuddyName,
            userEquipped: equipped,
            opponentMood: snap.mixUnlocked ? OpponentMood.smug : OpponentMood.closed,
            accentColor: accent,
            vsTextColor: Colors.white,
            avatarSize: 36,
            vsBadgeSize: 26,
            isLocked: !snap.mixUnlocked,
            showGradientTint: false,
            compactInline: true,
          ),
          const SizedBox(height: 10),
          if (snap.mixUnlocked)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: tokens.bentoCompartment,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: tokens.borderSubtle),
                      ),
                      child: Center(
                        child: Text(
                          snap.mixBestScore > 0
                              ? context.tr('mastery_duel.best_score_pill', args: ['${snap.mixBestScore}'], fallback: 'Best: ${snap.mixBestScore} pts')
                              : context.tr('mastery_duel.ready_to_play', fallback: 'Ready to play'),
                          textAlign: TextAlign.center,
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: accent,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: VowlBentoButton(
                      label: context.tr('mastery_duel.play_btn', fallback: 'Play'),
                      leadingIcon: Icons.play_arrow_rounded,
                      minHeight: 40,
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      onTap: onTap,
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(10)),
              child: Text(
                context.tr(
                  'mastery_duel.mix_progress',
                  args: ['${snap.totalCompletedLevels}', '${MasteryDuelRepository.minQuestionsPerDuel}'],
                  fallback: '${snap.totalCompletedLevels}/${MasteryDuelRepository.minQuestionsPerDuel} completed',
                ),
                textAlign: TextAlign.center,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
