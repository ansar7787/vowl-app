import 'package:equatable/equatable.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_question.dart';

/// Final outcome of a completed Mastery Duel match.
enum MasteryDuelOutcome { win, loss, draw }

/// Per-question summary preserved for the end-of-duel review sheet.
class MasteryDuelAnswerReview extends Equatable {
  final MasteryDuelQuestion question;
  final int? selectedIndex;
  final bool didTimeout;
  final bool isCorrect;

  const MasteryDuelAnswerReview({
    required this.question,
    required this.selectedIndex,
    required this.didTimeout,
    required this.isCorrect,
  });

  @override
  List<Object?> get props => [question, selectedIndex, didTimeout, isCorrect];
}

/// Complete post-match summary including score, knockout state, and coin reward status.
class MasteryDuelResult extends Equatable {
  final String categoryId;
  final String gameKey;
  final MasteryDuelOutcome outcome;
  final bool isKnockout;
  final int playerScore;
  final int botScore;
  final int playerLives;
  final int botLives;
  final int playerTotalTimeMs;
  final int botTotalTimeMs;
  final int coinsAwarded;
  final int coinsQueued;
  final bool dailyCapReached;
  final bool isNewBest;
  final bool earnedCrown;
  final List<MasteryDuelAnswerReview> reviews;

  const MasteryDuelResult({
    required this.categoryId,
    required this.gameKey,
    required this.outcome,
    required this.isKnockout,
    required this.playerScore,
    required this.botScore,
    required this.playerLives,
    required this.botLives,
    required this.playerTotalTimeMs,
    required this.botTotalTimeMs,
    required this.coinsAwarded,
    required this.coinsQueued,
    required this.dailyCapReached,
    required this.isNewBest,
    required this.earnedCrown,
    required this.reviews,
  });

  /// Returns a copy with updated coin credit fields after persistence.
  MasteryDuelResult copyWith({
    int? coinsAwarded,
    int? coinsQueued,
    bool? dailyCapReached,
    bool? isNewBest,
    bool? earnedCrown,
  }) {
    return MasteryDuelResult(
      categoryId: categoryId,
      gameKey: gameKey,
      outcome: outcome,
      isKnockout: isKnockout,
      playerScore: playerScore,
      botScore: botScore,
      playerLives: playerLives,
      botLives: botLives,
      playerTotalTimeMs: playerTotalTimeMs,
      botTotalTimeMs: botTotalTimeMs,
      coinsAwarded: coinsAwarded ?? this.coinsAwarded,
      coinsQueued: coinsQueued ?? this.coinsQueued,
      dailyCapReached: dailyCapReached ?? this.dailyCapReached,
      isNewBest: isNewBest ?? this.isNewBest,
      earnedCrown: earnedCrown ?? this.earnedCrown,
      reviews: reviews,
    );
  }

  @override
  List<Object?> get props => [
    categoryId,
    gameKey,
    outcome,
    isKnockout,
    playerScore,
    botScore,
    playerLives,
    botLives,
    playerTotalTimeMs,
    botTotalTimeMs,
    coinsAwarded,
    coinsQueued,
    dailyCapReached,
    isNewBest,
    earnedCrown,
    reviews,
  ];
}
