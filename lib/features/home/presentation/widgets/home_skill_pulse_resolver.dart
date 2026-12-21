import 'package:flutter/material.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Resolved weakest core English pillar for `HomeLeaguePulseTile`.
class WeakestSkillPillar {
  final String label;
  final String primaryCategory;
  final QuestType questType;
  final int completedLevels;
  final int totalLevels;
  final double ratio;
  final int percent;

  const WeakestSkillPillar({
    required this.label,
    required this.primaryCategory,
    required this.questType,
    required this.completedLevels,
    required this.totalLevels,
    required this.ratio,
    required this.percent,
  });

  /// Evaluates Speaking, Listening, Vocabulary, and Grammar completion ratios
  /// for [user] and returns the pillar with the lowest mastery percentage.
  static WeakestSkillPillar resolve(BuildContext context, UserEntity user) {
    final specs =
        <({String key, String fallback, QuestType type, List<String> cats})>[
          (
            key: 'home.pillar_speaking',
            fallback: 'Speaking',
            type: QuestType.speaking,
            cats: ['speaking', 'accent', 'roleplay'],
          ),
          (
            key: 'home.pillar_listening',
            fallback: 'Listening',
            type: QuestType.listening,
            cats: ['listening'],
          ),
          (
            key: 'home.pillar_vocabulary',
            fallback: 'Vocabulary',
            type: QuestType.vocabulary,
            cats: ['vocabulary', 'reading'],
          ),
          (
            key: 'home.pillar_grammar',
            fallback: 'Grammar',
            type: QuestType.grammar,
            cats: ['grammar', 'writing', 'eliteMastery'],
          ),
        ];

    WeakestSkillPillar? weakest;
    var lowestRatio = 2.0;

    for (final spec in specs) {
      var completed = 0;
      var total = 0;
      for (final cat in spec.cats) {
        final stats = CategoryGamesLogic.getCategoryStats(user, cat);
        completed += stats.completedLevels;
        total += stats.totalLevels;
      }
      final ratio = total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;
      if (ratio < lowestRatio) {
        lowestRatio = ratio;
        weakest = WeakestSkillPillar(
          label: context.tr(spec.key, fallback: spec.fallback),
          primaryCategory: spec.cats.first,
          questType: spec.type,
          completedLevels: completed,
          totalLevels: total,
          ratio: ratio,
          percent: (ratio * 100).round(),
        );
      }
    }
    return weakest!;
  }
}
