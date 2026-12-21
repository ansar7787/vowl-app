import 'package:flutter/material.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Shared mastery tier descriptor across `HomeScreen` and `GamesScreen`.
typedef MasteryTierDescriptor = ({
  String name,
  String emoji,
  Color color,
  Color textColor,
  int tierMin,
  int tierMax,
  String nextTierName,
  String nextTierEmoji,
});

/// Canonical sequential ordering, mastery tiers, and display formatting for Vowl's 9 skill realms.
class CategoryJourneyCatalog {
  const CategoryJourneyCatalog._();

  /// Resolves the shared Beginner-Master tier metadata from [totalCleared].
  static MasteryTierDescriptor masteryTierFor(
    BuildContext context,
    int totalCleared, {
    required bool isDark,
  }) {
    if (totalCleared < 25) {
      final c = isDark ? AppColors.bronzeLight : AppColors.bronzeInk;
      return (
        name: context.tr('adventure.tier_beginner', fallback: 'Beginner'),
        emoji: '🥉',
        color: AppColors.bronze,
        textColor: c,
        tierMin: 0,
        tierMax: 25,
        nextTierName: context.tr('adventure.tier_novice', fallback: 'Novice'),
        nextTierEmoji: '🥈',
      );
    }
    if (totalCleared < 75) {
      final c = isDark ? AppColors.silverLight : AppColors.silverInk;
      return (
        name: context.tr('adventure.tier_novice', fallback: 'Novice'),
        emoji: '🥈',
        color: AppColors.silverFill,
        textColor: c,
        tierMin: 25,
        tierMax: 75,
        nextTierName: context.tr('adventure.tier_adept', fallback: 'Adept'),
        nextTierEmoji: '🥇',
      );
    }
    if (totalCleared < 150) {
      final c = AppColors.gold;
      return (
        name: context.tr('adventure.tier_adept', fallback: 'Adept'),
        emoji: '🥇',
        color: c,
        textColor: isDark ? AppColors.goldLight : AppColors.goldInk,
        tierMin: 75,
        tierMax: 150,
        nextTierName: context.tr('adventure.tier_expert', fallback: 'Expert'),
        nextTierEmoji: '💎',
      );
    }
    if (totalCleared < 300) {
      final c = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0369A1);
      return (
        name: context.tr('adventure.tier_expert', fallback: 'Expert'),
        emoji: '💎',
        color: c,
        textColor: c,
        tierMin: 150,
        tierMax: 300,
        nextTierName: context.tr('adventure.tier_master', fallback: 'Master'),
        nextTierEmoji: '👑',
      );
    }
    final c = isDark ? const Color(0xFFC084FC) : const Color(0xFF7E22CE);
    return (
      name: context.tr('adventure.tier_master', fallback: 'Master'),
      emoji: '👑',
      color: c,
      textColor: c,
      tierMin: 300,
      tierMax: 500,
      nextTierName: '500',
      nextTierEmoji: '👑',
    );
  }

  /// Canonical sequential learning journey order across all 9 disciplines.
  static const List<QuestType> journeySteps = [
    QuestType.vocabulary,
    QuestType.listening,
    QuestType.reading,
    QuestType.grammar,
    QuestType.writing,
    QuestType.speaking,
    QuestType.accent,
    QuestType.roleplay,
    QuestType.eliteMastery,
  ];

  /// Returns the English title-cased display name for [type].
  static String formatCategoryTitle(QuestType type) {
    switch (type) {
      case QuestType.vocabulary:
        return 'Vocabulary';
      case QuestType.listening:
        return 'Listening';
      case QuestType.reading:
        return 'Reading';
      case QuestType.grammar:
        return 'Grammar';
      case QuestType.writing:
        return 'Writing';
      case QuestType.speaking:
        return 'Speaking';
      case QuestType.accent:
        return 'Accent';
      case QuestType.roleplay:
        return 'Roleplay';
      case QuestType.eliteMastery:
        return 'Elite Mastery';
    }
  }
}
