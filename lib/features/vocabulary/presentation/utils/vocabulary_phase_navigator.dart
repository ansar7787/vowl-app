import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/phases/phase_progress_recorder.dart';

/// Unified Learn/Practice phase-completion recorder and navigator across
/// the 12 Vocabulary games.
class VocabularyPhaseNavigator {
  VocabularyPhaseNavigator._();

  /// Records completion of [phase] (`'learn'` or `'practice'`) for [gameType]
  /// at [level], runs [onOverrideComplete] if supplied (used by widget tests),
  /// or routes via `GoRouter.maybeOf(context)?.pushReplacement(...)` with a
  /// safe `Navigator.maybePop()` fallback outside `GoRouter`.
  static void completePhase(
    BuildContext context, {
    required String gameType,
    required int level,
    required String phase,
    String category = 'vocabulary',
    VoidCallback? onOverrideComplete,
  }) {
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
        '$routePrefix?category=$category&gameType=$gameType&level=$level';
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
