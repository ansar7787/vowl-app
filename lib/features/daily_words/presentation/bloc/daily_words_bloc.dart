import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/daily_words/domain/entities/word_progress.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/notification_service.dart';
import 'package:vowl/core/utils/daily_completion_bus.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_rewards.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// EVENTS
// ═══════════════════════════════════════════════════════════════════════════════

/// Base event class for the [DailyWordsBloc].
abstract class DailyWordsEvent extends Equatable {
  const DailyWordsEvent();
  @override
  List<Object?> get props => [];
}

/// Initialises the service and loads today's words.
class DailyWordsLoadRequested extends DailyWordsEvent {
  final bool isPremium;
  final String? userId;
  final String? skillTier;
  final int totalLevelsCompleted;
  const DailyWordsLoadRequested({
    this.isPremium = false,
    this.userId,
    this.skillTier,
    this.totalLevelsCompleted = 0,
  });
  @override
  List<Object?> get props => [
    isPremium,
    userId,
    skillTier,
    totalLevelsCompleted,
  ];
}

/// User taps "I know this word" or swipes to mark a word as learned.
class DailyWordMarkedLearned extends DailyWordsEvent {
  final DailyWord word;
  final bool mastered;
  const DailyWordMarkedLearned(this.word, {this.mastered = false});
  @override
  List<Object?> get props => [word, mastered];
}

/// User taps "Review Later" or skips a word.
class DailyWordMarkedReviewLater extends DailyWordsEvent {
  final DailyWord word;
  const DailyWordMarkedReviewLater(this.word);
  @override
  List<Object?> get props => [word];
}

/// User advances to the next word in today's set.
class DailyWordNextRequested extends DailyWordsEvent {
  const DailyWordNextRequested();
}

/// User navigates back to the previous word in today's set.
class DailyWordPreviousRequested extends DailyWordsEvent {
  const DailyWordPreviousRequested();
}

/// User completes the entire daily set.
class DailySessionCompleted extends DailyWordsEvent {
  const DailySessionCompleted();
}

/// User restarts / reviews today's session from the completion screen.
class DailySessionRestartRequested extends DailyWordsEvent {
  const DailySessionRestartRequested();
}

/// User reviews a word from the spaced-repetition queue.
class DailyWordReviewed extends DailyWordsEvent {
  final String wordId;
  final bool correct;
  final bool promoteToMastered;
  const DailyWordReviewed({
    required this.wordId,
    required this.correct,
    this.promoteToMastered = false,
  });
  @override
  List<Object?> get props => [wordId, correct, promoteToMastered];
}

/// Loads the Word Bank / review queue.
class WordBankLoadRequested extends DailyWordsEvent {
  final String query;
  final bool isPremium;
  final String? userId;
  final String? skillTier;
  final int totalLevelsCompleted;
  const WordBankLoadRequested({
    this.query = '',
    this.isPremium = false,
    this.userId,
    this.skillTier,
    this.totalLevelsCompleted = 0,
  });
  @override
  List<Object?> get props => [
    query,
    isPremium,
    userId,
    skillTier,
    totalLevelsCompleted,
  ];
}

/// Resets all progress (e.g. on account deletion).
class DailyWordsResetRequested extends DailyWordsEvent {
  const DailyWordsResetRequested();
}

// ═══════════════════════════════════════════════════════════════════════════════
// STATE
// ═══════════════════════════════════════════════════════════════════════════════

/// Status values representing the lifecycle of daily word flashcard sessions.
enum DailyWordsStatus {
  /// Initial idle state before word fetching begins.
  initial,

  /// In-flight state while loading daily words from cache or local asset bundles.
  loading,

  /// Active state with daily words loaded and ready for interaction.
  loaded,

  /// Completion state reached when all words for the current day are reviewed.
  sessionComplete,

  /// Failure state when words cannot be loaded.
  error,
}

/// State encapsulating active daily flashcards, mastery statistics, and review queues.
class DailyWordsState extends Equatable {
  final DailyWordsStatus status;
  final DailyWordSet? wordSet;
  final int currentIndex;
  final int streak;
  final int longestStreak;
  final int totalWordsLearned;
  final int currentDay;
  final List<WordProgress> wordBankEntries;
  final List<WordProgress> reviewQueue;
  final Map<String, int> masteryStats;
  final String? errorMessage;
  final Set<String> learnedThisSession;
  final Set<String> reviewedThisSession;
  final bool isReplay;

  const DailyWordsState({
    this.status = DailyWordsStatus.initial,
    this.wordSet,
    this.currentIndex = 0,
    this.streak = 0,
    this.longestStreak = 0,
    this.totalWordsLearned = 0,
    this.currentDay = 1,
    this.wordBankEntries = const [],
    this.reviewQueue = const [],
    this.masteryStats = const {},
    this.errorMessage,
    this.learnedThisSession = const {},
    this.reviewedThisSession = const {},
    this.isReplay = false,
  });

  /// The currently displayed word, or null if out of bounds.
  DailyWord? get currentWord {
    if (wordSet == null) return null;
    if (currentIndex >= wordSet!.words.length) return null;
    return wordSet!.words[currentIndex];
  }

  /// Total words in today's set.
  int get totalWords => wordSet?.words.length ?? 0;

  /// Whether the user can navigate back to the previous word in the session.
  bool get canGoPrevious =>
      currentIndex > 0 && status == DailyWordsStatus.loaded;

  /// Whether the user has gone through all today's words.
  bool get isSessionDone =>
      wordSet != null && currentIndex >= wordSet!.words.length;

  /// Clamped/wrapped day (1..750) for asset resolution.
  int get effectiveDay => ((currentDay - 1) % 750) + 1;

  /// Multi-year mastery cycle (Cycle 1 for days 1..750, Cycle 2 for 751..1500, etc.).
  int get cycle => ((currentDay - 1) ~/ 750) + 1;

  DailyWordsState copyWith({
    DailyWordsStatus? status,
    DailyWordSet? wordSet,
    int? currentIndex,
    int? streak,
    int? longestStreak,
    int? totalWordsLearned,
    int? currentDay,
    List<WordProgress>? wordBankEntries,
    List<WordProgress>? reviewQueue,
    Map<String, int>? masteryStats,
    String? errorMessage,
    Set<String>? learnedThisSession,
    Set<String>? reviewedThisSession,
    bool? isReplay,
  }) {
    return DailyWordsState(
      status: status ?? this.status,
      wordSet: wordSet ?? this.wordSet,
      currentIndex: currentIndex ?? this.currentIndex,
      streak: streak ?? this.streak,
      longestStreak: longestStreak ?? this.longestStreak,
      totalWordsLearned: totalWordsLearned ?? this.totalWordsLearned,
      currentDay: currentDay ?? this.currentDay,
      wordBankEntries: wordBankEntries ?? this.wordBankEntries,
      reviewQueue: reviewQueue ?? this.reviewQueue,
      masteryStats: masteryStats ?? this.masteryStats,
      errorMessage: errorMessage ?? this.errorMessage,
      learnedThisSession: learnedThisSession ?? this.learnedThisSession,
      reviewedThisSession: reviewedThisSession ?? this.reviewedThisSession,
      isReplay: isReplay ?? this.isReplay,
    );
  }

  @override
  List<Object?> get props => [
    status,
    wordSet,
    currentIndex,
    streak,
    longestStreak,
    totalWordsLearned,
    currentDay,
    wordBankEntries,
    reviewQueue,
    masteryStats,
    errorMessage,
    learnedThisSession,
    reviewedThisSession,
    isReplay,
  ];
}

// ═══════════════════════════════════════════════════════════════════════════════
// BLOC
// ═══════════════════════════════════════════════════════════════════════════════

class DailyWordsBloc extends Bloc<DailyWordsEvent, DailyWordsState> {
  final DailyWordsService _service;

  DailyWordsBloc({required DailyWordsService service})
    : _service = service,
      super(const DailyWordsState()) {
    on<DailyWordsLoadRequested>(_onLoadRequested);
    on<DailyWordMarkedLearned>(_onWordMarkedLearned);
    on<DailyWordMarkedReviewLater>(_onWordMarkedReviewLater);
    on<DailyWordNextRequested>(_onNextRequested);
    on<DailyWordPreviousRequested>(_onPreviousRequested);
    on<DailySessionCompleted>(_onSessionCompleted);
    on<DailySessionRestartRequested>(_onSessionRestartRequested);
    on<DailyWordReviewed>(_onWordReviewed);
    on<WordBankLoadRequested>(_onWordBankLoadRequested);
    on<DailyWordsResetRequested>(_onResetRequested);
  }

  // ── Handlers ──────────────────────────────────────────────────────────────

  Future<void> _onLoadRequested(
    DailyWordsLoadRequested event,
    Emitter<DailyWordsState> emit,
  ) async {
    emit(state.copyWith(status: DailyWordsStatus.loading));

    try {
      await _service.init(
        userId: event.userId,
        skillTier: event.skillTier,
        totalLevelsCompleted: event.totalLevelsCompleted,
      );
      final wordSet = await _service.loadTodaysWords(
        isPremium: event.isPremium,
      );

      if (wordSet == null || wordSet.words.isEmpty) {
        emit(
          state.copyWith(
            status: DailyWordsStatus.error,
            errorMessage: 'No words available for today. Check back tomorrow!',
          ),
        );
        return;
      }

      if (_service.isTodayCompleted) {
        final breakdown = _todayBreakdown(wordSet);
        final resolvedDay = _service.completedDay > 0
            ? _service.completedDay
            : (_service.currentDay > 0 ? _service.currentDay : wordSet.day);
        emit(
          state.copyWith(
            status: DailyWordsStatus.sessionComplete,
            wordSet: wordSet,
            currentIndex: wordSet.words.length,
            streak: _service.streak,
            longestStreak: _service.longestStreak,
            totalWordsLearned: _service.totalWordsLearned,
            currentDay: resolvedDay,
            reviewQueue: _service.wordsForReview,
            masteryStats: _service.masteryStats,
            learnedThisSession: breakdown.learned,
            reviewedThisSession: breakdown.review,
            isReplay: true,
            errorMessage: null,
          ),
        );
        return;
      }

      // O(1) hash map lookup per word instead of repeated O(N log N) sorting
      int startingIndex = 0;
      for (int i = 0; i < wordSet.words.length; i++) {
        final id = wordSet.words[i].id;
        if (_service.hasWordEntry(id)) {
          startingIndex = i + 1;
        } else {
          break;
        }
      }

      final breakdown = _todayBreakdown(wordSet);
      if (startingIndex >= wordSet.words.length) {
        final resolvedDay = _service.completedDay > 0
            ? _service.completedDay
            : (_service.currentDay > 0 ? _service.currentDay : wordSet.day);
        emit(
          state.copyWith(
            status: DailyWordsStatus.sessionComplete,
            wordSet: wordSet,
            currentIndex: startingIndex,
            streak: _service.streak,
            longestStreak: _service.longestStreak,
            totalWordsLearned: _service.totalWordsLearned,
            currentDay: resolvedDay,
            reviewQueue: _service.wordsForReview,
            masteryStats: _service.masteryStats,
            learnedThisSession: breakdown.learned,
            reviewedThisSession: breakdown.review,
            isReplay: true,
            errorMessage: null,
          ),
        );
        return;
      }

      try {
        final dueWordsList = _service.wordsForReview
            .map((w) => w.word)
            .toList();
        await di.sl<NotificationService>().scheduleDailyWordsReminder(
          dueWords: dueWordsList,
          streak: _service.streak,
        );
      } catch (e) {
        if (kDebugMode) debugPrint('Failed to schedule reminder on load: $e');
      }

      emit(
        state.copyWith(
          status: DailyWordsStatus.loaded,
          wordSet: wordSet,
          currentIndex: startingIndex,
          streak: _service.streak,
          longestStreak: _service.longestStreak,
          totalWordsLearned: _service.totalWordsLearned,
          currentDay: _service.currentDay,
          reviewQueue: _service.wordsForReview,
          masteryStats: _service.masteryStats,
          learnedThisSession: breakdown.learned,
          reviewedThisSession: breakdown.review,
          isReplay: false,
          errorMessage: null,
        ),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('DailyWordsBloc: load failed: $e');
      emit(
        state.copyWith(
          status: DailyWordsStatus.error,
          errorMessage: 'Failed to load daily words. Please try again.',
        ),
      );
    }
  }

  /// Splits today's word deck into real mastered vs queued-review counts.
  ({Set<String> learned, Set<String> review}) _todayBreakdown(
    DailyWordSet wordSet,
  ) {
    final learned = <String>{};
    final review = <String>{};
    for (final word in wordSet.words) {
      if (_service.isWordLearned(word.id)) {
        learned.add(word.id);
      } else if (_service.hasWordEntry(word.id)) {
        review.add(word.id);
      }
    }
    return (learned: learned, review: review);
  }

  Future<void> _onWordMarkedLearned(
    DailyWordMarkedLearned event,
    Emitter<DailyWordsState> emit,
  ) async {
    await _service.markWordLearned(event.word, mastered: event.mastered);
    final updatedLearned = Set<String>.from(state.learnedThisSession)
      ..add(event.word.id);
    final updatedReviewed = Set<String>.from(state.reviewedThisSession)
      ..remove(event.word.id);

    emit(
      state.copyWith(
        totalWordsLearned: _service.totalWordsLearned,
        masteryStats: _service.masteryStats,
        wordBankEntries: _service.wordBankEntries,
        learnedThisSession: updatedLearned,
        reviewedThisSession: updatedReviewed,
      ),
    );
  }

  Future<void> _onWordMarkedReviewLater(
    DailyWordMarkedReviewLater event,
    Emitter<DailyWordsState> emit,
  ) async {
    await _service.markWordNeedsReview(event.word);
    final updatedReviewed = Set<String>.from(state.reviewedThisSession)
      ..add(event.word.id);
    final updatedLearned = Set<String>.from(state.learnedThisSession)
      ..remove(event.word.id);

    emit(
      state.copyWith(
        masteryStats: _service.masteryStats,
        wordBankEntries: _service.wordBankEntries,
        reviewQueue: _service.wordsForReview,
        learnedThisSession: updatedLearned,
        reviewedThisSession: updatedReviewed,
      ),
    );
  }

  Future<void> _onNextRequested(
    DailyWordNextRequested event,
    Emitter<DailyWordsState> emit,
  ) async {
    final nextIndex = state.currentIndex + 1;
    if (nextIndex >= state.totalWords) {
      final wasAlreadyCompletedToday = _service.isTodayCompleted;
      await _service.completeDailySession();
      DailyCompletionBus.notifyCompleted();

      final completedDay = _service.completedDay > 0
          ? _service.completedDay
          : (_service.currentDay > 0 ? _service.currentDay : (state.wordSet?.day ?? 1));

      final breakdown =
          (state.learnedThisSession.isEmpty &&
              state.reviewedThisSession.isEmpty &&
              state.wordSet != null)
          ? _todayBreakdown(state.wordSet!)
          : (learned: state.learnedThisSession, review: state.reviewedThisSession);

      // Emit sessionComplete IMMEDIATELY with fresh streak/stats and 0ms UI delay
      emit(
        state.copyWith(
          status: DailyWordsStatus.sessionComplete,
          currentIndex: nextIndex,
          currentDay: completedDay,
          streak: _service.streak,
          longestStreak: _service.longestStreak,
          totalWordsLearned: _service.totalWordsLearned,
          reviewQueue: _service.wordsForReview,
          masteryStats: _service.masteryStats,
          learnedThisSession: breakdown.learned,
          reviewedThisSession: breakdown.review,
          isReplay: state.isReplay || wasAlreadyCompletedToday,
        ),
      );

      // Only award daily XP/Coin rewards once per calendar day
      if (!wasAlreadyCompletedToday) {
        unawaited(_handleBackgroundCompletionTasks(completedDay));
      }
    } else {
      emit(state.copyWith(currentIndex: nextIndex));
    }
  }

  Future<void> _handleBackgroundCompletionTasks(int completedDay) async {
    if (di.sl.isRegistered<UpdateUserRewards>()) {
      try {
        await di.sl<UpdateUserRewards>().call(
          UpdateUserRewardsParams(
            gameType: 'daily_words',
            xpIncrease: 5,
            coinIncrease: 10,
            level: completedDay,
          ),
        );
        if (di.sl.isRegistered<AuthBloc>()) {
          di.sl<AuthBloc>().add(
            AuthLevelCompletedOptimistic(
              gameType: 'daily_words',
              level: completedDay,
              xp: 5,
              coins: 10,
            ),
          );
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('DailyWordsBloc: failed to update rewards: $e');
        }
      }
    }
    if (di.sl.isRegistered<NotificationService>()) {
      try {
        final dueWordsList = _service.wordsForReview
            .map((w) => w.word)
            .toList();
        await di.sl<NotificationService>().scheduleDailyWordsReminder(
          dueWords: dueWordsList,
          streak: _service.streak,
        );
      } catch (e) {
        if (kDebugMode) debugPrint('Failed to schedule reminder: $e');
      }
    }
  }

  void _onPreviousRequested(
    DailyWordPreviousRequested event,
    Emitter<DailyWordsState> emit,
  ) {
    if (state.currentIndex > 0) {
      emit(state.copyWith(currentIndex: state.currentIndex - 1));
    }
  }

  Future<void> _onSessionCompleted(
    DailySessionCompleted event,
    Emitter<DailyWordsState> emit,
  ) async {
    await _service.completeDailySession();
    DailyCompletionBus.notifyCompleted();
    if (di.sl.isRegistered<UpdateUserRewards>()) {
      try {
        await di.sl<UpdateUserRewards>().call(
          UpdateUserRewardsParams(
            gameType: 'daily_words',
            xpIncrease: 5,
            coinIncrease: 10,
            level: _service.completedDay > 0
                ? _service.completedDay
                : _service.currentDay,
          ),
        );
        if (di.sl.isRegistered<AuthBloc>()) {
          final levelNumber = _service.completedDay > 0
              ? _service.completedDay
              : _service.currentDay;
          di.sl<AuthBloc>().add(
            AuthLevelCompletedOptimistic(
              gameType: 'daily_words',
              level: levelNumber,
              xp: 5,
              coins: 10,
            ),
          );
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('DailyWordsBloc: failed to update rewards: $e');
        }
      }
    }
    emit(
      state.copyWith(
        status: DailyWordsStatus.sessionComplete,
        currentDay: _service.completedDay > 0
            ? _service.completedDay
            : _service.currentDay,
      ),
    );
  }

  void _onSessionRestartRequested(
    DailySessionRestartRequested event,
    Emitter<DailyWordsState> emit,
  ) {
    emit(
      state.copyWith(
        status: DailyWordsStatus.loaded,
        currentIndex: 0,
        learnedThisSession: const {},
        reviewedThisSession: const {},
        isReplay: true,
      ),
    );
  }

  Future<void> _onWordReviewed(
    DailyWordReviewed event,
    Emitter<DailyWordsState> emit,
  ) async {
    await _service.recordReview(
      event.wordId,
      correct: event.correct,
      promoteToMastered: event.promoteToMastered,
    );
    final isKnownNow = event.correct || event.promoteToMastered;
    final updatedLearned = Set<String>.from(state.learnedThisSession);
    final updatedReviewed = Set<String>.from(state.reviewedThisSession);
    if (isKnownNow) {
      updatedLearned.add(event.wordId);
      updatedReviewed.remove(event.wordId);
    } else {
      updatedReviewed.add(event.wordId);
      updatedLearned.remove(event.wordId);
    }
    emit(
      state.copyWith(
        wordBankEntries: _service.wordBankEntries,
        reviewQueue: _service.wordsForReview,
        masteryStats: _service.masteryStats,
        totalWordsLearned: _service.totalWordsLearned,
        learnedThisSession: updatedLearned,
        reviewedThisSession: updatedReviewed,
      ),
    );
    DailyCompletionBus.notifyCompleted();
  }

  Future<void> _onWordBankLoadRequested(
    WordBankLoadRequested event,
    Emitter<DailyWordsState> emit,
  ) async {
    // Ensure service is initialized if opened directly from WordBank route
    await _service.init(
      userId: event.userId,
      skillTier: event.skillTier,
      totalLevelsCompleted: event.totalLevelsCompleted,
    );
    if (_service.todaysWords == null) {
      await _service.loadTodaysWords(isPremium: event.isPremium);
    }
    final results = _service.searchWordBank(
      event.query,
      isPremium: event.isPremium,
    );
    emit(
      state.copyWith(
        status: DailyWordsStatus.loaded,
        wordBankEntries: results,
        reviewQueue: _service.wordsForReview,
        masteryStats: _service.masteryStats,
      ),
    );
  }

  Future<void> _onResetRequested(
    DailyWordsResetRequested event,
    Emitter<DailyWordsState> emit,
  ) async {
    await _service.reset();
    emit(const DailyWordsState());
  }
}
