import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/duel_buddy_stage.dart';

/// Clean Swiss Bento CTA launching the category-scoped offline Mastery Duel Hub.
/// Returns [SizedBox.shrink] for categories not supported by [MasteryDuelRepository].
class MasteryDuelEntryButton extends StatelessWidget {
  final String categoryId;
  final bool compact;
  final bool embedded;

  const MasteryDuelEntryButton({
    super.key,
    required this.categoryId,
    this.compact = false,
    this.embedded = false,
  });

  void _openHub(BuildContext context) {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().selection();
      }
    } catch (_) {}
    final normalized = CategoryGamesLogic.normalizeCategoryKey(categoryId);
    context.push(
      '${AppRouter.masteryDuelRoute}?categoryId=${Uri.encodeComponent(normalized)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!MasteryDuelRepository.isCategorySupported(categoryId)) {
      return const SizedBox.shrink();
    }

    final user = context.select((AuthBloc bloc) => bloc.state.user);
    if (user == null) return const SizedBox.shrink();

    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final catTheme = LevelThemeHelper.getCategoryTheme(categoryId, isDark: isDark);
    final baseColor = CategoryColors.forCategory(categoryId);
    final accentColor = CategoryColors.accessibleAccent(baseColor, isDark: isDark);
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final games = CategoryGamesLogic.getGamesForCategory(categoryId);
    int unlockedGames = 0;
    for (final g in games) {
      if (user.completedLevels[g.name]?.isNotEmpty ?? false) {
        unlockedGames++;
      }
    }

    if (compact) {
      final compactLabel = context.tr(
        'mastery_duel.compact_duel_cta',
        fallback: '1v1 Duel',
      );
      return Semantics(
        button: true,
        label: compactLabel,
        child: Material(
          color: accentColor,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _openHub(context),
            child: Container(
              constraints: const BoxConstraints(minHeight: 38),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.swords, size: 14, color: Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    compactLabel,
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final subtitle = unlockedGames > 0
        ? context.tr(
            'mastery_duel.entry_mode_unlocked_sub',
            args: ['$unlockedGames', '${games.length}'],
            fallback: '$unlockedGames/${games.length} modes ready',
          )
        : context.tr(
            'mastery_duel.entry_mode_locked_sub',
            fallback: 'Complete 1 level to unlock',
          );
    final coinWinLabel = context.tr(
      'mastery_duel.coin_win_short',
      args: ['${MasteryDuelRepository.winCoinReward}'],
      fallback: '+${MasteryDuelRepository.winCoinReward} coins',
    );

    final userBuddyKey = VowlAssets.resolveMascotKey(user.vowlMascot);
    final userBuddyName = VowlAssets.resolveBuddyDisplayName(
      user.vowlMascot,
      customNickname: user.getBuddyNickname(),
      context: context,
    );
    final equipped = user.effectiveEquippedAccessories;
    const opponentName = VowlAssets.opponentDefaultName;
    final opponentMood = unlockedGames > 0
        ? OpponentMood.determined
        : OpponentMood.neutral;

    final innerRows = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DuelBuddyStage(
          userBuddyKey: userBuddyKey,
          userBuddyName: userBuddyName,
          userEquipped: equipped,
          opponentName: opponentName,
          opponentMood: opponentMood,
          accentColor: accentColor,
          vsTextColor: CategoryColors.onColor(categoryId),
          avatarSize: embedded ? 30 : 32,
          vsBadgeSize: embedded ? 22 : 24,
          isLocked: unlockedGames == 0,
          showGradientTint: false,
          showContainerBox: !embedded,
          compactInline: true,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              unlockedGames > 0
                  ? (embedded ? LucideIcons.swords : catTheme.icon)
                  : Icons.lock_outline_rounded,
              size: 14,
              color: unlockedGames > 0 ? accentColor : tokens.textSecondary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                subtitle,
                softWrap: true,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: unlockedGames > 0
                      ? tokens.textPrimary
                      : tokens.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: tokens.rewardContainer,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: goldAccent.withValues(alpha: 0.30)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const VowlCoinIcon(size: 12),
                  const SizedBox(width: 4),
                  Text(
                    coinWinLabel,
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: goldAccent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 5),
            Icon(
              isRtl
                  ? Icons.arrow_back_ios_new_rounded
                  : Icons.arrow_forward_ios_rounded,
              size: 12,
              color: accentColor,
            ),
          ],
        ),
      ],
    );

    if (embedded) {
      return VowlBentoCard(
        onTap: () => _openHub(context),
        borderRadius: 14,
        backgroundColor: tokens.bentoCompartment,
        borderColor: accentColor.withValues(alpha: 0.32),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        semanticsLabel:
            '$userBuddyName vs $opponentName. $subtitle. $coinWinLabel.',
        child: innerRows,
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
      child: VowlBentoCard(
        onTap: () => _openHub(context),
        borderRadius: 16,
        borderColor: accentColor.withValues(alpha: isDark ? 0.48 : 0.38),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        semanticsLabel:
            '$userBuddyName vs $opponentName. $subtitle. $coinWinLabel.',
        child: innerRows,
      ),
    );
  }
}
