import 'package:flutter/widgets.dart';
import 'package:vowl/core/presentation/phases/phase_navigator.dart';

/// Unified Learn/Practice phase-completion recorder and navigator across
/// the 12 Vocabulary games.
///
/// Delegates to [PhaseNavigator.completePhase].
class VocabularyPhaseNavigator {
  VocabularyPhaseNavigator._();

  /// Records completion of [phase] (`'learn'` or `'practice'`) for [gameType]
  /// at [level] and navigates cleanly to the next phase.
  static void completePhase(
    BuildContext context, {
    required String gameType,
    required int level,
    required String phase,
    String category = 'vocabulary',
    VoidCallback? onOverrideComplete,
  }) => PhaseNavigator.completePhase(
    context,
    gameType: gameType,
    level: level,
    phase: phase,
    category: category,
    onOverrideComplete: onOverrideComplete,
  );
}
