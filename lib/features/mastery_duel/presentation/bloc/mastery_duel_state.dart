import 'package:equatable/equatable.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_bot_profile.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_question.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';

/// Base state for [MasteryDuelCubit].
abstract class MasteryDuelState extends Equatable {
  const MasteryDuelState();

  @override
  List<Object?> get props => [];
}

class MasteryDuelInitial extends MasteryDuelState {
  const MasteryDuelInitial();
}

class MasteryDuelLoading extends MasteryDuelState {
  const MasteryDuelLoading();
}

class MasteryDuelFaceOff extends MasteryDuelState {
  final String categoryId;
  final String gameKey;
  final String gameTitle;
  final MasteryDuelBotProfile botProfile;
  final List<MasteryDuelQuestion> questions;
  final int winStreak;
  final int countdownSeconds;

  const MasteryDuelFaceOff({
    required this.categoryId,
    required this.gameKey,
    required this.gameTitle,
    required this.botProfile,
    required this.questions,
    this.winStreak = 0,
    this.countdownSeconds = 3,
  });

  MasteryDuelFaceOff copyWith({int? countdownSeconds}) {
    return MasteryDuelFaceOff(
      categoryId: categoryId,
      gameKey: gameKey,
      gameTitle: gameTitle,
      botProfile: botProfile,
      questions: questions,
      winStreak: winStreak,
      countdownSeconds: countdownSeconds ?? this.countdownSeconds,
    );
  }

  @override
  List<Object?> get props => [
    categoryId,
    gameKey,
    gameTitle,
    botProfile,
    questions,
    winStreak,
    countdownSeconds,
  ];
}

class MasteryDuelError extends MasteryDuelState {
  final String message;
  const MasteryDuelError(this.message);

  @override
  List<Object?> get props => [message];
}

class MasteryDuelPlaying extends MasteryDuelState {
  final String categoryId;
  final String gameKey;
  final String gameTitle;
  final MasteryDuelBotProfile botProfile;
  final List<MasteryDuelQuestion> questions;
  final int currentIndex;
  final int playerScore;
  final int botScore;
  final int playerLives;
  final int botLives;
  final int playerStreak;
  final int playerTotalTimeMs;
  final int botTotalTimeMs;
  final int? playerSelectedOption;
  final bool playerAnswered;
  final bool playerTimedOut;
  final bool botAnswered;
  final bool? botWasCorrect;
  final bool roundRevealing;
  final List<MasteryDuelAnswerReview> reviews;

  const MasteryDuelPlaying({
    required this.categoryId,
    required this.gameKey,
    required this.gameTitle,
    required this.botProfile,
    required this.questions,
    required this.currentIndex,
    required this.playerScore,
    required this.botScore,
    required this.playerLives,
    required this.botLives,
    required this.playerStreak,
    required this.playerTotalTimeMs,
    required this.botTotalTimeMs,
    required this.playerSelectedOption,
    required this.playerAnswered,
    required this.playerTimedOut,
    required this.botAnswered,
    required this.botWasCorrect,
    required this.roundRevealing,
    required this.reviews,
  });

  MasteryDuelQuestion get currentQuestion => questions[currentIndex];
  int get totalRounds => questions.length;

  MasteryDuelPlaying copyWith({
    int? currentIndex,
    int? playerScore,
    int? botScore,
    int? playerLives,
    int? botLives,
    int? playerStreak,
    int? playerTotalTimeMs,
    int? botTotalTimeMs,
    int? Function()? playerSelectedOption,
    bool? playerAnswered,
    bool? playerTimedOut,
    bool? botAnswered,
    bool? Function()? botWasCorrect,
    bool? roundRevealing,
    List<MasteryDuelAnswerReview>? reviews,
  }) {
    return MasteryDuelPlaying(
      categoryId: categoryId,
      gameKey: gameKey,
      gameTitle: gameTitle,
      botProfile: botProfile,
      questions: questions,
      currentIndex: currentIndex ?? this.currentIndex,
      playerScore: playerScore ?? this.playerScore,
      botScore: botScore ?? this.botScore,
      playerLives: playerLives ?? this.playerLives,
      botLives: botLives ?? this.botLives,
      playerStreak: playerStreak ?? this.playerStreak,
      playerTotalTimeMs: playerTotalTimeMs ?? this.playerTotalTimeMs,
      botTotalTimeMs: botTotalTimeMs ?? this.botTotalTimeMs,
      playerSelectedOption: playerSelectedOption != null
          ? playerSelectedOption()
          : this.playerSelectedOption,
      playerAnswered: playerAnswered ?? this.playerAnswered,
      playerTimedOut: playerTimedOut ?? this.playerTimedOut,
      botAnswered: botAnswered ?? this.botAnswered,
      botWasCorrect: botWasCorrect != null
          ? botWasCorrect()
          : this.botWasCorrect,
      roundRevealing: roundRevealing ?? this.roundRevealing,
      reviews: reviews ?? this.reviews,
    );
  }

  @override
  List<Object?> get props => [
    categoryId,
    gameKey,
    gameTitle,
    botProfile,
    questions,
    currentIndex,
    playerScore,
    botScore,
    playerLives,
    botLives,
    playerStreak,
    playerTotalTimeMs,
    botTotalTimeMs,
    playerSelectedOption,
    playerAnswered,
    playerTimedOut,
    botAnswered,
    botWasCorrect,
    roundRevealing,
    reviews,
  ];
}

class MasteryDuelFinished extends MasteryDuelState {
  final MasteryDuelResult result;
  final MasteryDuelBotProfile botProfile;
  final String gameTitle;

  const MasteryDuelFinished({
    required this.result,
    required this.botProfile,
    required this.gameTitle,
  });

  @override
  List<Object?> get props => [result, botProfile, gameTitle];
}
