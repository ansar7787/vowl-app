import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/data/constants/quest_registry.dart';
import 'package:vowl/core/presentation/phases/phase_progress_recorder.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Unified phased-route entry resolver and phase-completion navigator across
/// all 3-phase categories (`vocabulary`, `elite_mastery`, etc.).
class PhaseNavigator {
  PhaseNavigator._();

  /// Resolves the appropriate entry route (`/learn`, `/practice`, or `/game`)
  /// for launching [gameType] at [level].
  ///
  /// Single-phase categories always resolve directly to `/game`. Phased
  /// categories check the user's [UserEntity.getCompletedPhases] and route
  /// sequentially through `/learn` -> `/practice` -> `/game`.
  static String resolveEntryRoute({
    UserEntity? user,
    required String category,
    required String gameType,
    required int level,
  }) {
    final resolvedCategory = QuestRegistry.gameToCategory[gameType] ?? category;
    final encodedCategory = Uri.encodeQueryComponent(resolvedCategory);
    final encodedGame = Uri.encodeQueryComponent(gameType);

    if (!QuestRegistry.isPhasedGame(gameType)) {
      return '/game?category=$encodedCategory&gameType=$encodedGame&level=$level';
    }

    final completedPhases =
        user?.getCompletedPhases(gameType, level) ?? const {};
    if (!completedPhases.contains('learn')) {
      return '/learn?category=$encodedCategory&gameType=$encodedGame&level=$level';
    }
    if (!completedPhases.contains('practice')) {
      return '/practice?category=$encodedCategory&gameType=$encodedGame&level=$level';
    }
    return '/game?category=$encodedCategory&gameType=$encodedGame&level=$level';
  }

  /// Records completion of [phase] (`'learn'` or `'practice'`) for [gameType]
  /// at [level], runs [onOverrideComplete] if supplied (used by widget tests),
  /// or routes via `GoRouter.maybeOf(context)?.pushReplacement(...)` with a
  /// safe `Navigator.maybePop()` fallback outside `GoRouter`.
  static void completePhase(
    BuildContext context, {
    required String gameType,
    required int level,
    required String phase,
    String? category,
    VoidCallback? onOverrideComplete,
  }) {
    final resolvedCategory =
        category ?? QuestRegistry.gameToCategory[gameType] ?? 'vocabulary';
    PhaseProgressRecorder.recordPhaseCompleted(
      context,
      gameType: gameType,
      level: level,
      phase: phase,
    );
    if (onOverrideComplete != null) {
      onOverrideComplete();
      return;
    }
    if (!context.mounted) return;
    final routePrefix = phase == 'learn' ? '/practice' : '/game';
    final target =
        '$routePrefix?category=${Uri.encodeQueryComponent(resolvedCategory)}&gameType=${Uri.encodeQueryComponent(gameType)}&level=$level';
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.pushReplacement(target);
    } else {
      final navigator = Navigator.maybeOf(context);
      if (navigator != null && navigator.canPop()) {
        navigator.pop();
      }
    }
  }
}
