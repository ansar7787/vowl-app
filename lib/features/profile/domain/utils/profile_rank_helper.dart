import 'package:flutter/material.dart';
import 'package:vowl/core/constants/badge_constants.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Pure learning & rank telemetry resolver for the Clean-Slate `/profile` hub.
class ProfileRankHelper {
  const ProfileRankHelper._();

  static String resolveRankTitle(BuildContext context, int level) {
    if (level >= 500) {
      return context.tr('profile.rank_grandmaster', fallback: 'GRANDMASTER');
    } else if (level >= 400) {
      return context.tr('profile.rank_legend', fallback: 'LEGEND');
    } else if (level >= 300) {
      return context.tr('profile.rank_sovereign', fallback: 'SOVEREIGN');
    } else if (level >= 200) {
      return context.tr('profile.rank_master', fallback: 'MASTER');
    } else if (level >= 100) {
      return context.tr('profile.rank_expert', fallback: 'EXPERT');
    } else if (level >= 50) {
      return context.tr('profile.rank_adept', fallback: 'ADEPT');
    } else if (level >= 25) {
      return context.tr('profile.rank_scholar', fallback: 'SCHOLAR');
    } else if (level >= 10) {
      return context.tr('profile.rank_apprentice', fallback: 'APPRENTICE');
    }
    return context.tr('profile.rank_explorer', fallback: 'EXPLORER');
  }

  /// Sums gameplay stars (3★ performance stars) earned across all games.
  static int countGameplayStars(UserEntity user) {
    int total = 0;
    for (final perGame in user.starRatings.values) {
      perGame.forEach((key, value) {
        if (key != 'magic_stars' && key != 'claimed_chests') total += value;
      });
    }
    return total;
  }

  static const List<String> _skillCategories = [
    'vocabulary',
    'grammar',
    'listening',
    'reading',
    'writing',
    'speaking',
    'accent',
    'roleplay',
    'elite_mastery',
  ];

  /// Resolves the learner's highest-mastery English skill category label and %.
  static ({String categoryId, String label, int percent}) resolveTopSkill(
    UserEntity user,
  ) {
    String bestCat = _skillCategories.first;
    double bestProgress = -1.0;

    for (final cat in _skillCategories) {
      final stats = CategoryGamesLogic.getCategoryStats(user, cat);
      if (stats.progress > bestProgress) {
        bestProgress = stats.progress;
        bestCat = cat;
      }
    }

    final pct = bestProgress > 0 ? (bestProgress * 100).round().clamp(1, 100) : 0;
    return (
      categoryId: bestCat,
      label: GameHelper.toDisplayTitleCase(bestCat),
      percent: pct,
    );
  }

  static int countClaimableLevelMilestones(UserEntity user) {
    int count = 0;
    for (final b in BadgeConstants.badges) {
      if (b.minLevel != null &&
          user.level >= b.minLevel! &&
          !user.claimedLevelMilestones.contains(b.minLevel!)) {
        count++;
      }
    }
    return count;
  }

  static ({int earned, int total, BadgeData? nextTarget, double nextRatio})
      resolveTrophySummary(UserEntity user) {
    const badges = BadgeConstants.badges;
    int earned = 0;
    BadgeData? nextTarget;

    for (final b in badges) {
      final unlocked = user.badges.contains(b.id) ||
          (b.minLevel != null &&
              (user.claimedLevelMilestones.contains(b.minLevel!) ||
                  user.level >= b.minLevel!));
      if (unlocked) {
        earned++;
      } else {
        nextTarget ??= b;
      }
    }

    double ratio = 1.0;
    if (nextTarget?.minLevel != null && nextTarget!.minLevel! > 1) {
      ratio = (user.level / nextTarget.minLevel!).clamp(0.05, 1.0);
    } else if (nextTarget != null) {
      ratio = 0.05;
    }

    return (
      earned: earned,
      total: badges.length,
      nextTarget: nextTarget,
      nextRatio: ratio,
    );
  }
}
