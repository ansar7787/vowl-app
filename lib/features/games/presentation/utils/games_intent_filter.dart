import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/utils/resume_target_resolver.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Commuter-smart play-style intents on `GamesScreen`.
enum GamesPlayIntent {
  all,
  quietNoMic,
  voiceAndMic,
  twoMinBlitz,
  starHunt,
  untried,
}

/// Day-seeded featured arcade sequence descriptor.
class FeaturedArcadeRun {
  final String sequenceId;
  final String titleKey;
  final String titleFallback;
  final String subtitleKey;
  final String subtitleFallback;
  final String targetLabel;
  final String durationLabel;

  const FeaturedArcadeRun({
    required this.sequenceId,
    required this.titleKey,
    required this.titleFallback,
    required this.subtitleKey,
    required this.subtitleFallback,
    required this.targetLabel,
    required this.durationLabel,
  });
}

/// Level entry stuck at `1★` or `2★` ready for perfectionist replay.
class StarHuntTarget {
  final GameSubtype subtype;
  final int level;
  final int currentStars;

  const StarHuntTarget({
    required this.subtype,
    required this.level,
    required this.currentStars,
  });
}

/// Pure deterministic filters, day-seeded Arcade challenge rotation, and
/// 3-star perfectionist target extraction for `GamesScreen`.
class GamesIntentFilter {
  GamesIntentFilter._();

  static const Set<QuestType> _quietCategories = {
    QuestType.vocabulary,
    QuestType.reading,
    QuestType.writing,
    QuestType.grammar,
  };

  static const Set<QuestType> _voiceCategories = {
    QuestType.speaking,
    QuestType.accent,
    QuestType.roleplay,
  };

  static const Set<GameSubtype> _blitzSubtypes = {
    GameSubtype.flashcards,
    GameSubtype.synonymSearch,
    GameSubtype.antonymSearch,
    GameSubtype.grammarQuest,
    GameSubtype.wordReorder,
    GameSubtype.minimalPairs,
    GameSubtype.repeatSentence,
    GameSubtype.readAndMatch,
    GameSubtype.speedSpelling,
    GameSubtype.idiomMatch,
    GameSubtype.collocations,
    GameSubtype.articleInsertion,
  };

  static const List<FeaturedArcadeRun> _featuredPool = [
    FeaturedArcadeRun(
      sequenceId: 'rapid_recall',
      titleKey: 'games.featured_rapid_title',
      titleFallback: '60s Speed Blitz Run',
      subtitleKey: 'games.featured_rapid_sub',
      subtitleFallback: 'Fast mix of vocab and quick recall',
      targetLabel: 'Aim for 3★',
      durationLabel: '3 Rounds',
    ),
    FeaturedArcadeRun(
      sequenceId: 'smart_focus',
      titleKey: 'games.featured_smart_title',
      titleFallback: 'Adaptive Skill Mix',
      subtitleKey: 'games.featured_smart_sub',
      subtitleFallback: '3 quick rounds tailored to you',
      targetLabel: 'Aim for 3★',
      durationLabel: '3 Rounds',
    ),
    FeaturedArcadeRun(
      sequenceId: 'sentence_lab',
      titleKey: 'games.featured_sentence_title',
      titleFallback: 'Sentence Structure Boss Run',
      subtitleKey: 'games.featured_sentence_sub',
      subtitleFallback: 'Build clean sentences fast',
      targetLabel: 'Aim for 3★',
      durationLabel: '3 Rounds',
    ),
    FeaturedArcadeRun(
      sequenceId: 'daily_workout',
      titleKey: 'games.featured_workout_title',
      titleFallback: 'All-Rounder Gauntlet',
      subtitleKey: 'games.featured_workout_sub',
      subtitleFallback: 'Listening, words, and speed in one run',
      targetLabel: 'Aim for 3★',
      durationLabel: '3 Rounds',
    ),
  ];

  /// Returns non-legacy [GameSubtype]s matching [intent] for [user].
  static List<GameSubtype> filterGames(
    GamesPlayIntent intent,
    UserEntity user,
  ) {
    final active = GameSubtype.values
        .where((s) => !s.isLegacy)
        .toList(growable: false);

    switch (intent) {
      case GamesPlayIntent.all:
        return active;
      case GamesPlayIntent.quietNoMic:
        return active
            .where((s) => _quietCategories.contains(s.category))
            .toList(growable: false);
      case GamesPlayIntent.voiceAndMic:
        return active
            .where((s) => _voiceCategories.contains(s.category))
            .toList(growable: false);
      case GamesPlayIntent.twoMinBlitz:
        return active
            .where((s) => _blitzSubtypes.contains(s))
            .toList(growable: false);
      case GamesPlayIntent.starHunt:
        final huntIds = findStarHuntTargets(
          user,
          limit: 50,
        ).map((e) => e.subtype).toSet();
        return active
            .where((s) => huntIds.contains(s))
            .toList(growable: false);
      case GamesPlayIntent.untried:
        return active.where((s) {
          final cleared = user.completedLevels[s.name];
          return cleared == null || cleared.isEmpty;
        }).toList(growable: false);
    }
  }

  /// Extracts up to [limit] cleared levels rated `1★` or `2★` for 3★ replay.
  static List<StarHuntTarget> findStarHuntTargets(
    UserEntity user, {
    int limit = 3,
  }) {
    final results = <StarHuntTarget>[];
    for (final s in GameSubtype.values) {
      if (s.isLegacy) continue;
      final ratings = user.starRatings[s.name];
      if (ratings == null || ratings.isEmpty) continue;
      final total = CurriculumManifest.getLevels(s.name);
      final sortedEntries = ratings.entries.toList()
        ..sort((a, b) {
          final la = int.tryParse(a.key) ?? 9999;
          final lb = int.tryParse(b.key) ?? 9999;
          return la.compareTo(lb);
        });
      for (final entry in sortedEntries) {
        final lvl = int.tryParse(entry.key);
        if (lvl == null || lvl < 1 || (total > 0 && lvl > total)) continue;
        if (entry.value >= 1 && entry.value < 3) {
          results.add(
            StarHuntTarget(subtype: s, level: lvl, currentStars: entry.value),
          );
          break;
        }
      }
      if (results.length >= limit) break;
    }
    return results;
  }

  /// Resolves a [ResumeTarget] for launching [subtype] from filtered lists.
  static ResumeTarget buildTargetFor(GameSubtype subtype, UserEntity user) {
    final total = CurriculumManifest.getLevels(subtype.name);
    final completed = user.completedLevels[subtype.name] ?? const <int>[];
    return ResumeTarget(
      category: subtype.category,
      subtype: subtype,
      nextLevel: ResumeTargetResolver.resolveNextLevel(completed, total),
      progressCount: ResumeTargetResolver.countValidCleared(completed, total),
      progressMax: total > 0 ? total : 20,
    );
  }

  /// Deterministic day-seeded Featured Arcade Run.
  static FeaturedArcadeRun resolveFeaturedRun({DateTime? now}) {
    final date = now ?? DateTime.now();
    final seed = date.year * 372 + date.month * 31 + date.day;
    return _featuredPool[seed % _featuredPool.length];
  }
}
