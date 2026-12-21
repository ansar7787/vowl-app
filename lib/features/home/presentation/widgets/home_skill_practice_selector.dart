import 'package:flutter/material.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/resume_target_resolver.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/home_skill_pulse_resolver.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';

/// Resolved personalized Skill Practice tile state for [HomeQuickPracticeStrip].
class SkillScenario {
  final GameSubtype subtype;
  final int cleared;
  final int total;
  final int nextLevel;
  final int stars;

  const SkillScenario({
    required this.subtype,
    required this.cleared,
    required this.total,
    required this.nextLevel,
    required this.stars,
  });
}

/// Personalized selector choosing 4 Skill Practice modes per learner:
/// 1. Excludes the primary Hero Lesson game so Home never duplicates cards.
/// 2. Prioritizes up to 2 started modes closest to the next 5-level milestone.
/// 3. Includes an unplayed mode from [WeakestSkillPillar].
/// 4. Fills remaining slots with [SkillTier]-matched games.
class HomeSkillPracticeSelector {
  const HomeSkillPracticeSelector._();

  static const Map<SkillTier, List<GameSubtype>> _tierPools = {
    SkillTier.beginner: [
      GameSubtype.flashcards,
      GameSubtype.repeatSentence,
      GameSubtype.writingEmail,
      GameSubtype.travelDesk,
      GameSubtype.audioMultipleChoice,
      GameSubtype.grammarQuest,
    ],
    SkillTier.intermediate: [
      GameSubtype.jobInterview,
      GameSubtype.branchingDialogue,
      GameSubtype.writingEmail,
      GameSubtype.audioMultipleChoice,
      GameSubtype.phrasalVerbs,
      GameSubtype.travelDesk,
    ],
    SkillTier.advanced: [
      GameSubtype.elevatorPitch,
      GameSubtype.accentShadowing,
      GameSubtype.academicWord,
      GameSubtype.storyBuilder,
      GameSubtype.idioms,
      GameSubtype.speedSpelling,
    ],
  };

  static int _countStars(Map<String, int>? raw) {
    if (raw == null || raw.isEmpty) return 0;
    var sum = 0;
    raw.forEach((key, value) {
      if (key != 'magic_stars' && key != 'claimed_chests') sum += value;
    });
    return sum;
  }

  static SkillScenario _toScenario(UserEntity user, GameSubtype subtype) {
    final completed = user.completedLevels[subtype.name] ?? const <int>[];
    final total = CurriculumManifest.getLevels(subtype.name);
    return SkillScenario(
      subtype: subtype,
      cleared: ResumeTargetResolver.countValidCleared(completed, total),
      total: total,
      nextLevel: ResumeTargetResolver.resolveNextLevel(completed, total),
      stars: _countStars(user.starRatings[subtype.name]),
    );
  }

  static SkillTier _effectiveTier(UserEntity user) {
    final explicit = SkillTier.tryParse(user.skillTier);
    if (explicit != null) return explicit;
    if (user.totalLevelsCompleted >= 25) return SkillTier.advanced;
    if (user.totalLevelsCompleted >= 5) return SkillTier.intermediate;
    return SkillTier.beginner;
  }

  static List<T> _rotateList<T>(List<T> items, int seed) {
    if (items.length <= 1) return items;
    final offset = (seed.abs()) % items.length;
    if (offset == 0) return items;
    return <T>[...items.sublist(offset), ...items.sublist(0, offset)];
  }

  static List<SkillScenario> select(
    BuildContext context,
    UserEntity user, {
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    final seed = dayOfYear * 31 + user.id.hashCode + user.totalLevelsCompleted;
    final heroSubtype = ResumeTargetResolver.resolvePrimary(user).subtype;
    final active = <SkillScenario>[];
    final seen = <GameSubtype>{?heroSubtype};
    final result = <SkillScenario>[];
    final usedCats = <QuestType>{};

    for (final subtype in GameSubtype.values) {
      if (subtype.isLegacy || seen.contains(subtype)) continue;
      final item = _toScenario(user, subtype);
      if (item.cleared > 0 && item.cleared < item.total) active.add(item);
    }
    active.sort((a, b) {
      final aToMilestone = 5 - (a.cleared % 5);
      final bToMilestone = 5 - (b.cleared % 5);
      final cmp = aToMilestone.compareTo(bToMilestone);
      return cmp != 0 ? cmp : b.cleared.compareTo(a.cleared);
    });
    for (final item in active.take(2)) {
      seen.add(item.subtype);
      usedCats.add(item.subtype.category);
      result.add(item);
    }

    final weakestCat = WeakestSkillPillar.resolve(context, user).primaryCategory;
    final weakestGames = _rotateList(
      CategoryGamesLogic.getGamesForCategory(weakestCat)
          .where((s) => !s.isLegacy && !seen.contains(s))
          .toList(),
      seed,
    );
    if (weakestGames.isNotEmpty) {
      final pick = weakestGames.first;
      seen.add(pick);
      usedCats.add(pick.category);
      result.add(_toScenario(user, pick));
    }

    final rotatedTier = _rotateList(_tierPools[_effectiveTier(user)]!, seed);
    final rotatedAll = _rotateList(
      GameSubtype.values.where((s) => !s.isLegacy).toList(),
      seed,
    );
    final candidates = [...rotatedTier, ...rotatedAll];
    for (final sub in candidates) {
      if (result.length >= 4) break;
      if (seen.contains(sub) || usedCats.contains(sub.category)) continue;
      seen.add(sub);
      usedCats.add(sub.category);
      result.add(_toScenario(user, sub));
    }
    for (final sub in candidates) {
      if (result.length >= 4) break;
      if (seen.contains(sub)) continue;
      seen.add(sub);
      result.add(_toScenario(user, sub));
    }
    return result;
  }
}
