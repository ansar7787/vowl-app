import 'dart:math' as math;

import 'package:vowl/core/data/constants/category_journey_catalog.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';

/// Resolved resume or starter quest target shared by both `HomeScreen` and
/// `GamesScreen` so the two tabs always recommend a coherent next step.
class ResumeTarget {
  final QuestType category;
  final GameSubtype? subtype;
  final int nextLevel;
  final int progressCount;
  final int progressMax;
  final bool isPlacementStarter;
  final SkillTier? matchedTier;

  const ResumeTarget({
    required this.category,
    required this.subtype,
    required this.nextLevel,
    required this.progressCount,
    required this.progressMax,
    this.isPlacementStarter = false,
    this.matchedTier,
  });
}

/// Shared curriculum-resume and Day-1 placement resolver.
class ResumeTargetResolver {
  const ResumeTargetResolver._();

  static int countValidCleared(List<int> completed, int maxLevels) {
    if (maxLevels <= 0 || completed.isEmpty) return 0;
    return completed.where((l) => l >= 1 && l <= maxLevels).toSet().length;
  }

  static int resolveNextLevel(List<int> completed, int maxLevels) {
    if (maxLevels <= 0) return 1;
    final valid = completed.where((l) => l >= 1 && l <= maxLevels).toSet();
    if (valid.isEmpty) return 1;
    final highest = valid.reduce(math.max);
    if (highest < maxLevels) return highest + 1;
    for (int level = 1; level <= maxLevels; level++) {
      if (!valid.contains(level)) return level;
    }
    return maxLevels;
  }

  /// Resolves the learner's primary Day-1 quest matched to onboarding `skillTier`.
  static ResumeTarget placementStarterFor(UserEntity user) {
    final tier = SkillTier.tryParse(user.skillTier) ?? SkillTier.beginner;
    final GameSubtype starterSubtype = switch (tier) {
      SkillTier.advanced => GameSubtype.situationalResponse,
      SkillTier.intermediate => GameSubtype.tenseMastery,
      SkillTier.beginner => GameSubtype.flashcards,
    };
    final total = CurriculumManifest.getLevels(starterSubtype.name);
    final completed =
        user.completedLevels[starterSubtype.name] ?? const <int>[];
    return ResumeTarget(
      category: starterSubtype.category,
      subtype: starterSubtype,
      nextLevel: resolveNextLevel(completed, total),
      progressCount: countValidCleared(completed, total),
      progressMax: total > 0 ? total : 20,
      isPlacementStarter: true,
      matchedTier: tier,
    );
  }

  /// Resolves the learner's single #1 next action across Home & Games.
  static ResumeTarget resolvePrimary(UserEntity user) {
    final tier = SkillTier.tryParse(user.skillTier);

    // 1. Honor most recent non-legacy unmastered quest from recentActivities
    for (final activity in user.recentActivities) {
      if (activity['type'] != 'quest') continue;
      final gameTypeRaw = (activity['gameType'] as String?)?.trim();
      if (gameTypeRaw == null || gameTypeRaw.isEmpty) continue;

      GameSubtype? candidate;
      final normalized = gameTypeRaw.toLowerCase();
      for (final s in GameSubtype.values) {
        if (!s.isLegacy && s.name.toLowerCase() == normalized) {
          candidate = s;
          break;
        }
      }
      if (candidate == null) continue;

      final total = CurriculumManifest.getLevels(candidate.name);
      final completed = user.completedLevels[candidate.name] ?? const <int>[];
      final validCount = countValidCleared(completed, total);

      if (total > 0 && validCount < total) {
        return ResumeTarget(
          category: candidate.category,
          subtype: candidate,
          nextLevel: resolveNextLevel(completed, total),
          progressCount: validCount,
          progressMax: total,
          matchedTier: tier,
        );
      }
    }

    // 2. Active partial phased level (learn/practice started before Lv.1 mastery)
    for (final category in CategoryJourneyCatalog.journeySteps) {
      for (final candidate in CategoryGamesLogic.getGamesForCategory(
        category.name,
      )) {
        if (candidate.isLegacy) continue;
        final total = CurriculumManifest.getLevels(candidate.name);
        final phasesForGame = user.phaseProgress[candidate.name];
        if (total > 0 && phasesForGame != null && phasesForGame.isNotEmpty) {
          final completed =
              user.completedLevels[candidate.name] ?? const <int>[];
          final validCount = countValidCleared(completed, total);
          if (validCount < total) {
            return ResumeTarget(
              category: candidate.category,
              subtype: candidate,
              nextLevel: resolveNextLevel(completed, total),
              progressCount: validCount,
              progressMax: total,
              matchedTier: tier,
            );
          }
        }
      }
    }

    // 3. Active in-progress subtype with highest momentum across completedLevels
    GameSubtype? activeSubtype;
    int activeCompletedCount = 0;
    int activeTotal = 0;
    List<int> activeCompletedList = const <int>[];

    for (final category in CategoryJourneyCatalog.journeySteps) {
      for (final candidate in CategoryGamesLogic.getGamesForCategory(
        category.name,
      )) {
        if (candidate.isLegacy) continue;
        final total = CurriculumManifest.getLevels(candidate.name);
        final completed =
            user.completedLevels[candidate.name] ?? const <int>[];
        final count = countValidCleared(completed, total);
        if (total > 0 &&
            count > 0 &&
            count < total &&
            count > activeCompletedCount) {
          activeSubtype = candidate;
          activeCompletedCount = count;
          activeTotal = total;
          activeCompletedList = completed;
        }
      }
    }

    if (activeSubtype != null) {
      return ResumeTarget(
        category: activeSubtype.category,
        subtype: activeSubtype,
        nextLevel: resolveNextLevel(activeCompletedList, activeTotal),
        progressCount: activeCompletedCount,
        progressMax: activeTotal,
        matchedTier: tier,
      );
    }

    // 4. Day-1 / zero-completed placement recommendation
    if (user.totalLevelsCompleted == 0) {
      return placementStarterFor(user);
    }

    // 5. Balanced lowest-progress uncompleted category fallback
    QuestType recommendedType = CategoryJourneyCatalog.journeySteps.first;
    int lowestCleared = 1 << 30;
    bool foundUncompletedCategory = false;

    for (final type in CategoryJourneyCatalog.journeySteps) {
      final cleared = user.getTotalCategoryLevelsCleared(type);
      final max = user.getMaxCategoryLevels(type);
      if (max > 0 && cleared < max && cleared < lowestCleared) {
        lowestCleared = cleared;
        recommendedType = type;
        foundUncompletedCategory = true;
      }
    }

    if (!foundUncompletedCategory) {
      recommendedType = CategoryJourneyCatalog.journeySteps.first;
    }

    final fallbackGames = CategoryGamesLogic.getGamesForCategory(
      recommendedType.name,
    );
    final firstSub = fallbackGames.isNotEmpty ? fallbackGames.first : null;
    final subTotal = firstSub != null
        ? CurriculumManifest.getLevels(firstSub.name)
        : 0;

    return ResumeTarget(
      category: recommendedType,
      subtype: firstSub,
      nextLevel: 1,
      progressCount: firstSub != null
          ? countValidCleared(
              user.completedLevels[firstSub.name] ?? const <int>[],
              subTotal,
            )
          : user.getTotalCategoryLevelsCleared(recommendedType),
      progressMax: firstSub != null && subTotal > 0
          ? subTotal
          : user.getMaxCategoryLevels(recommendedType),
      matchedTier: tier,
    );
  }

  /// Resolves up to [limit] quick-jump cards for GamesScreen's horizontal strip.
  ///
  /// For Day-1 learners (`totalLevelsCompleted == 0`), returns tier-matched
  /// Starter Picks (Placement Pick + Speaking + Vocabulary) without duplicates.
  static List<ResumeTarget> resolveQuickStrip(
    UserEntity user, {
    int limit = 3,
  }) {
    final results = <ResumeTarget>[];
    final seenSubtypes = <GameSubtype>{};

    void addUnique(ResumeTarget target) {
      if (results.length >= limit) return;
      if (target.subtype != null && !seenSubtypes.add(target.subtype!)) {
        return;
      }
      results.add(target);
    }

    if (user.totalLevelsCompleted == 0) {
      addUnique(placementStarterFor(user));
      for (final sub in const [
        GameSubtype.repeatSentence,
        GameSubtype.flashcards,
        GameSubtype.tenseMastery,
      ]) {
        final total = CurriculumManifest.getLevels(sub.name);
        addUnique(
          ResumeTarget(
            category: sub.category,
            subtype: sub,
            nextLevel: 1,
            progressCount: 0,
            progressMax: total > 0 ? total : 20,
            isPlacementStarter: true,
            matchedTier: SkillTier.tryParse(user.skillTier),
          ),
        );
      }
      return results;
    }

    addUnique(resolvePrimary(user));

    for (final activity in user.recentActivities) {
      if (results.length >= limit) break;
      if (activity['type'] != 'quest') continue;
      final gameTypeRaw = (activity['gameType'] as String?)?.trim();
      if (gameTypeRaw == null || gameTypeRaw.isEmpty) continue;
      final normalized = gameTypeRaw.toLowerCase();
      for (final s in GameSubtype.values) {
        if (!s.isLegacy && s.name.toLowerCase() == normalized) {
          final total = CurriculumManifest.getLevels(s.name);
          final completed = user.completedLevels[s.name] ?? const <int>[];
          final count = countValidCleared(completed, total);
          if (total > 0 && count < total) {
            addUnique(
              ResumeTarget(
                category: s.category,
                subtype: s,
                nextLevel: resolveNextLevel(completed, total),
                progressCount: count,
                progressMax: total,
              ),
            );
          }
          break;
        }
      }
    }

    for (final sub in const [
      GameSubtype.flashcards,
      GameSubtype.repeatSentence,
      GameSubtype.tenseMastery,
      GameSubtype.readAndAnswer,
    ]) {
      if (results.length >= limit) break;
      final total = CurriculumManifest.getLevels(sub.name);
      final completed = user.completedLevels[sub.name] ?? const <int>[];
      final count = countValidCleared(completed, total);
      if (total > 0 && count < total) {
        addUnique(
          ResumeTarget(
            category: sub.category,
            subtype: sub,
            nextLevel: resolveNextLevel(completed, total),
            progressCount: count,
            progressMax: total,
          ),
        );
      }
    }

    return results;
  }
}
