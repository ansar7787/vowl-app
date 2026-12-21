import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/daily_words/domain/entities/word_progress.dart';

/// Manages the Daily 10 Words feature: loading daily word sets from local
/// JSON assets, persisting learned-word progress, and implementing the
/// Leitner spaced-repetition scheduling algorithm.
///
/// **Zero server cost** â€” all data is local JSON + SharedPreferences.
class DailyWordsService {
  // â”€â”€ Constants â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Total number of day files available in the corpus (75 files x 10 days = 750 days).
  static const int totalDays = 750;

  /// Number of daily words unlocked free before progressive rewarded-ad gates.
  static const int freeWordLimit = 5;

  /// Total daily words included in each day's word set (10 words).
  static const int premiumWordLimit = 10;

  /// SharedPreferences keys.
  static const String _keyCurrentDay = 'daily_words_current_day';
  static const String _keyLastOpenDate = 'daily_words_last_open_date';
  static const String _keyLastCompletedDate = 'daily_words_last_completed_date';
  static const String _keyCompletedDay = 'daily_words_completed_day';
  static const String _keyWordBank = 'daily_words_bank';
  static const String _keyStreak = 'daily_words_streak';
  static const String _keyLongestStreak = 'daily_words_longest_streak';
  static const String _keyTotalWordsLearned = 'daily_words_total_learned';
  static const String _keyUnlockedTodayDate = 'daily_words_unlocked_date';
  static const String _keyUnlockedWordLimitToday = 'daily_words_unlocked_cap';

  /// Leitner box â†’ days until next review.
  static const List<int> _leitnerIntervals = [0, 1, 3, 7, 14, 30];

  // â”€â”€ Cached state â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  bool _isInitialized = false;
  String? _userId;
  int _currentDay = 1;
  int _completedDay = 0;
  int _streak = 0;
  int _longestStreak = 0;
  int _totalWordsLearned = 0;
  String _lastOpenDate = '';
  String _lastCompletedDate = '';
  String _unlockedTodayDate = '';
  int _unlockedWordLimitToday = freeWordLimit;
  DailyWordSet? _cachedWordSet;
  Map<String, WordProgress> _wordBank = {};

  /// Global reactive notifier triggered whenever daily status or word progress changes.
  static final ValueNotifier<int> changeNotifier = ValueNotifier<int>(0);

  /// Notifies all active subscribers that daily completion state or word progress has updated.
  static void notifyChanged() {
    changeNotifier.value++;
  }

  String _userKey(String base) =>
      (_userId != null && _userId!.isNotEmpty) ? '${base}_$_userId' : base;

  String? _resolveUserId(String? candidateUserId) {
    if (candidateUserId != null && candidateUserId.isNotEmpty) {
      return candidateUserId;
    }
    if (_userId != null && _userId!.isNotEmpty) {
      return _userId;
    }
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null && uid.isNotEmpty) {
        return uid;
      }
    } catch (_) {
      // Firebase not initialized in test environment or offline
    }
    return null;
  }

  // â”€â”€ Public getters â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  bool get isInitialized => _isInitialized;
  String? get activeUserId => _userId;
  int get currentDay => _currentDay;
  int get completedDay => _completedDay;
  String get lastCompletedDate => _lastCompletedDate;
  bool get isTodayCompleted => _lastCompletedDate == _todayString();

  /// Progressive free-user daily word allowance for today (`5 -> 7 -> 9 -> 10`).
  int get unlockedWordLimitToday {
    if (isTodayCompleted) return premiumWordLimit;
    final today = _todayString();
    if (_unlockedTodayDate != today) return freeWordLimit;
    return _unlockedWordLimitToday.clamp(freeWordLimit, premiumWordLimit);
  }

  /// Clamped/wrapped day guaranteed to fall in the range 1..[totalDays].
  static int calculateEffectiveDay(int day) => ((day - 1) % totalDays) + 1;

  int get effectiveDay => calculateEffectiveDay(_currentDay);

  int get streak => _streak;
  int get longestStreak => _longestStreak;
  int get totalWordsLearned => _totalWordsLearned;
  int get wordBankSize => _wordBank.length;
  DailyWordSet? get todaysWords => _cachedWordSet;

  /// Returns whether a word exists in the Word Bank and has been learned (Box >= 1).
  /// O(1) hash map lookup.
  bool isWordLearned(String wordId) {
    final entry = _wordBank[wordId];
    return entry != null && entry.box > 0;
  }

  /// Returns whether a word has any entry in the Word Bank (even Box 0 / Needs Review).
  bool hasWordEntry(String wordId) => _wordBank.containsKey(wordId);

  /// All words in the user's Word Bank, sorted by most-recently-learned first.
  List<WordProgress> get wordBankEntries {
    final entries = _wordBank.values.toList()
      ..sort((a, b) => b.learnedDate.compareTo(a.learnedDate));
    return entries;
  }

  /// Current date formatted as YYYY-MM-DD.
  String get todayDateString => _todayString();

  /// Returns whether a word was completed or practiced in today's session.
  bool isWordLearnedToday(String wordId) {
    final entry = _wordBank[wordId];
    if (entry != null && entry.learnedDate == _todayString()) return true;
    if (isTodayCompleted &&
        _cachedWordSet != null &&
        _cachedWordSet!.words.any((w) => w.id == wordId)) {
      return true;
    }
    return false;
  }

  /// All words completed or learned in today's daily session.
  List<WordProgress> get todayWords {
    final today = _todayString();
    final entries = _wordBank.values.where((wp) {
      if (wp.learnedDate == today) return true;
      if (isTodayCompleted &&
          _cachedWordSet != null &&
          _cachedWordSet!.words.any((w) => w.id == wp.wordId)) {
        return true;
      }
      return false;
    }).toList();
    entries.sort((a, b) => b.learnedDate.compareTo(a.learnedDate));
    return entries;
  }

  /// Words due for spaced-repetition review today (`box < 3` only).
  /// Mastered words (`box >= 3`) require no further scheduled review.
  List<WordProgress> get wordsForReview {
    final today = _todayString();
    return _wordBank.values.where((wp) {
      if (wp.box >= 3) return false;
      if (wp.nextReviewDate.isEmpty) return true; // Box 0..2 never scheduled
      return wp.nextReviewDate.compareTo(today) <= 0;
    }).toList();
  }

  /// Resolves the initial curriculum day matched to onboarding [skillTier]
  /// or curriculum progress so placed/intermediate/advanced learners start with
  /// real intermediate/advanced vocabulary rather than Day-1 "Saying Hello".
  static int recommendedStartDay({
    String? skillTier,
    int totalLevelsCompleted = 0,
  }) {
    final tier = skillTier?.trim().toLowerCase();
    if (tier == 'advanced' || totalLevelsCompleted >= 25) return 301;
    if (tier == 'intermediate' || totalLevelsCompleted >= 5) return 101;
    return 1;
  }

  // ── Initialisation ──────────────────────────────────────────────────────────

  /// Loads persisted state from SharedPreferences. Call once at app start or user change.
  Future<void> init({
    String? userId,
    String? skillTier,
    int totalLevelsCompleted = 0,
  }) async {
    final effectiveUserId = _resolveUserId(userId);
    if (_isInitialized && _userId == effectiveUserId) {
      await applyPlacementIfFresh(
        skillTier: skillTier,
        totalLevelsCompleted: totalLevelsCompleted,
      );
      return;
    }
    if (_userId != effectiveUserId) {
      _isInitialized = false;
      _currentDay = 1;
      _completedDay = 0;
      _streak = 0;
      _longestStreak = 0;
      _totalWordsLearned = 0;
      _lastOpenDate = '';
      _lastCompletedDate = '';
      _unlockedTodayDate = '';
      _unlockedWordLimitToday = freeWordLimit;
      _cachedWordSet = null;
      _wordBank.clear();
    }
    _userId = effectiveUserId;
    final hasUser = effectiveUserId != null && effectiveUserId.isNotEmpty;
    int? readInt(SharedPreferences prefs, String key) =>
        hasUser ? prefs.getInt(_userKey(key)) : prefs.getInt(key);
    String? readString(SharedPreferences prefs, String key) =>
        hasUser ? prefs.getString(_userKey(key)) : prefs.getString(key);
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedDay = readInt(prefs, _keyCurrentDay);
      _currentDay = savedDay ?? 1;

      final scopedCompletedDay = readInt(prefs, _keyCompletedDay);
      _completedDay = (scopedCompletedDay != null && scopedCompletedDay > 0)
          ? scopedCompletedDay
          : 0;

      _lastOpenDate = readString(prefs, _keyLastOpenDate) ?? '';

      final scopedCompletedDate = readString(prefs, _keyLastCompletedDate);
      final today = _todayString();
      _lastCompletedDate = scopedCompletedDate ?? '';

      _streak = readInt(prefs, _keyStreak) ?? 0;
      _longestStreak = readInt(prefs, _keyLongestStreak) ?? 0;
      _totalWordsLearned = readInt(prefs, _keyTotalWordsLearned) ?? 0;
      _unlockedTodayDate = readString(prefs, _keyUnlockedTodayDate) ?? '';
      _unlockedWordLimitToday = _unlockedTodayDate == today
          ? (readInt(prefs, _keyUnlockedWordLimitToday) ?? freeWordLimit)
                .clamp(freeWordLimit, premiumWordLimit)
          : freeWordLimit;

      // Load word bank
      final bankJson = readString(prefs, _keyWordBank);
      if (bankJson != null && bankJson.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(bankJson);
        _wordBank = decoded.map(
          (key, value) => MapEntry(
            key,
            WordProgress.fromJson(value as Map<String, dynamic>),
          ),
        );
      } else {
        _wordBank = {};
      }

      // Handle daily rollover
      await _checkDailyRollover();
      if (savedDay == null &&
          _wordBank.isEmpty &&
          _completedDay == 0 &&
          _totalWordsLearned == 0 &&
          _currentDay == 1) {
        final placed = recommendedStartDay(
          skillTier: skillTier,
          totalLevelsCompleted: totalLevelsCompleted,
        );
        if (placed != 1) {
          _currentDay = placed;
          _cachedWordSet = null;
          await _persist();
        }
      }
      _isInitialized = true;
      notifyChanged();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('DailyWordsService: init failed: $e');
      }
    }
  }

  /// Advances Day-1 default to [recommendedStartDay] when auth/placement state
  /// arrives after initial boot and no daily word progress exists yet.
  Future<void> applyPlacementIfFresh({
    String? skillTier,
    int totalLevelsCompleted = 0,
  }) async {
    if (_currentDay != 1 ||
        _completedDay != 0 ||
        _totalWordsLearned != 0 ||
        _wordBank.isNotEmpty) {
      return;
    }
    final targetDay = recommendedStartDay(
      skillTier: skillTier,
      totalLevelsCompleted: totalLevelsCompleted,
    );
    if (targetDay == 1) return;
    _currentDay = targetDay;
    _cachedWordSet = null;
    await _persist();
    notifyChanged();
  }

  // â”€â”€ Day rollover â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Future<void> _checkDailyRollover() async {
    final today = _todayString();
    if (_lastOpenDate == today) return; // Already opened today

    if (_lastOpenDate.isNotEmpty) {
      // Check if yesterday was the last open date (streak continues)
      // Calendar-day comparison avoids 24h duration edge cases.
      final lastDate = DateTime.tryParse(_lastOpenDate);
      final todayDate = DateTime.now();
      if (lastDate != null) {
        final lastCalendarDay = DateTime(
          lastDate.year,
          lastDate.month,
          lastDate.day,
        );
        final todayCalendarDay = DateTime(
          todayDate.year,
          todayDate.month,
          todayDate.day,
        );
        final diff = todayCalendarDay.difference(lastCalendarDay).inDays;
        if (diff == 1) {
          // Consecutive calendar day â€” increment streak
          _streak++;
        } else if (diff > 1) {
          // One or more days missed â€” reset streak
          _streak = 1;
        }
      }
    } else {
      // First ever open
      _streak = 1;
    }

    if (_streak > _longestStreak) {
      _longestStreak = _streak;
    }

    _lastOpenDate = today;
    await _persist();
  }

  // â”€â”€ Load today's words â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Loads the current day's word set from local JSON assets.
  /// If today's session is already completed, loads the completed day's words so
  /// the learner can practice today's words again without advancing early.
  Future<DailyWordSet?> loadTodaysWords({bool isPremium = false}) async {
    final targetDay = isTodayCompleted && _completedDay > 0
        ? _completedDay
        : _currentDay;
    final wordSet = await loadWordsForDay(targetDay, isPremium: isPremium);
    _cachedWordSet = wordSet;
    return wordSet;
  }

  /// Loads words for any specific curriculum day.
  Future<DailyWordSet?> loadWordsForDay(
    int targetDay, {
    bool isPremium = false,
  }) async {
    try {
      final day = calculateEffectiveDay(targetDay);
      final batchIndex = ((day - 1) ~/ 10) + 1;
      final startDay = (batchIndex - 1) * 10 + 1;
      final endDay = batchIndex * 10;

      final paddedStart = startDay.toString().padLeft(3, '0');
      final paddedEnd = endDay.toString().padLeft(3, '0');
      final path =
          'assets/curriculum/daily_words/daily_words_${paddedStart}_$paddedEnd.json';

      final jsonString = await rootBundle.loadString(path);
      if (jsonString.isEmpty) return null;

      final batchData = await compute(_parseWordBatchInIsolate, jsonString);
      if (batchData == null) return null;

      final data = batchData.days.firstWhere(
        (d) => d.day == day,
        orElse: () => batchData.days.first,
      );

      final wordSet = DailyWordSet(
        day: data.day,
        theme: data.theme,
        words: data.words,
      );

      return wordSet;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('DailyWordsService: Failed to load day $targetDay: $e');
      }
      return null;
    }
  }

  // â”€â”€ Word completion â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Unlocks the next progressive ad tier (`5 -> 7 -> 9 -> 10`) for today and
  /// notifies Home + Daily Words UI immediately.
  Future<int> unlockNextAdTierToday() async {
    final current = unlockedWordLimitToday;
    final next = current < 7
        ? 7
        : (current < 9 ? 9 : premiumWordLimit);
    _unlockedTodayDate = _todayString();
    _unlockedWordLimitToday = next;
    await _persist();
    return next;
  }

  /// Marks a word as learned (Box 1) or mastered (Box 3) and adds it to the Word Bank.
  ///
  /// If [mastered] is true (e.g. user passed Phase 2 Type-to-Confirm test),
  /// the word is directly placed into Box 3 (Mastered).
  /// If [mastered] is false (e.g. user skipped the typing test), it enters Box 1 (Learning).
  Future<void> markWordLearned(DailyWord word, {bool mastered = false}) async {
    final existing = _wordBank[word.id];
    final targetBox = mastered ? 3 : 1;
    if (existing != null && existing.box >= targetBox) return;

    final today = _todayString();
    final nextReview = targetBox >= 3
        ? '' // Mastered â€” recall verified!
        : _calculateNextReview(today, 1); // Box 1 = review tomorrow

    final isNewLearn = existing == null || existing.box == 0;
    _wordBank[word.id] = WordProgress(
      wordId: word.id,
      word: word.word,
      learnedDate: (existing != null && existing.learnedDate.isNotEmpty)
          ? existing.learnedDate
          : today,
      reviewCount: (existing?.reviewCount ?? 0) + (mastered ? 1 : 0),
      box: targetBox,
      nextReviewDate: nextReview,
      lastScore: mastered ? 3 : 1,
    );

    if (isNewLearn) {
      _totalWordsLearned++;
    }
    await _persist();
  }

  /// Records a word as needing review (Box 0) when user skips or taps "Review Later".
  ///
  /// Keeps progression without falsely incrementing [totalWordsLearned].
  Future<void> markWordNeedsReview(DailyWord word) async {
    final existing = _wordBank[word.id];
    if (existing != null && existing.box > 0) {
      // Word was previously learned in an earlier session; preserve mastery
      return;
    }

    final today = _todayString();
    _wordBank[word.id] = WordProgress(
      wordId: word.id,
      word: word.word,
      learnedDate: (existing != null && existing.learnedDate.isNotEmpty)
          ? existing.learnedDate
          : today,
      reviewCount: existing?.reviewCount ?? 0,
      box: 0, // Box 0 = Needs Review
      nextReviewDate: today,
      lastScore: 0,
    );

    await _persist();
  }

  /// Records a review result for a word in the spaced-repetition system.
  ///
  /// If [promoteToMastered] is true (e.g. user successfully passed "Test for Mastery" in Word Bank),
  /// the word is promoted directly to Box 3 (Mastered).
  /// If [correct] is true, the word advances to the next Leitner box.
  /// If false, it drops back to box 1 for immediate re-learning.
  Future<void> recordReview(
    String wordId, {
    required bool correct,
    bool promoteToMastered = false,
  }) async {
    final existing = _wordBank[wordId];
    if (existing == null) return;

    final today = _todayString();
    int newBox;
    if (promoteToMastered && correct) {
      newBox = 3; // Promoted straight to Mastered!
    } else if (correct) {
      newBox = (existing.box + 1).clamp(0, _leitnerIntervals.length - 1);
    } else {
      newBox = 1; // Drop back to box 1
    }

    final nextReview = newBox >= 3
        ? '' // Mastered â€” no more reviews needed
        : _calculateNextReview(today, _leitnerIntervals[newBox]);

    _wordBank[wordId] = existing.copyWith(
      box: newBox,
      reviewCount: existing.reviewCount + 1,
      nextReviewDate: nextReview,
      lastScore: correct ? (existing.lastScore + 1).clamp(0, 5) : 0,
    );

    await _persist();
  }

  /// Completes today's learning session and advances to the next day.
  /// Unbounded progression seamlessly enters multi-year mastery cycles (e.g. Day 751 = Cycle 2, Lesson 1).
  Future<void> completeDailySession() async {
    final today = _todayString();
    if (_lastCompletedDate == today) {
      // Already completed today! This is a replay session.
      // Do not increment _currentDay again or overwrite _completedDay.
      notifyChanged();
      return;
    }
    _lastCompletedDate = today;
    _completedDay = _currentDay;
    _currentDay++;
    await _persist();
    notifyChanged();
  }

  // â”€â”€ Word Bank search â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Searches the Word Bank for words matching the [query].
  ///
  /// Returns up to [limit] results. For free users, only the last 50 words
  /// are searchable.
  List<WordProgress> searchWordBank(
    String query, {
    int limit = 1000,
    bool isPremium = false,
  }) {
    if (query.isEmpty) {
      final entries = wordBankEntries;
      if (!isPremium && entries.length > 50) {
        return entries.sublist(0, 50);
      }
      return entries.length > limit ? entries.sublist(0, limit) : entries;
    }

    final lowerQuery = query.toLowerCase();
    var results =
        _wordBank.values
            .where((wp) => wp.word.toLowerCase().contains(lowerQuery))
            .toList()
          ..sort((a, b) => b.learnedDate.compareTo(a.learnedDate));

    if (!isPremium && results.length > 50) {
      results = results.sublist(0, 50);
    }

    return results.take(limit).toList();
  }

  // â”€â”€ Word details lookup â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Retrieves full word details (phonetic, definition, example) for a word ID.
  Future<DailyWord?> getWordDetails(String wordId) async {
    if (_cachedWordSet != null) {
      for (final w in _cachedWordSet!.words) {
        if (w.id == wordId) return w;
      }
    }

    final numStr = wordId.replaceAll(RegExp(r'[^0-9]'), '');
    final num = int.tryParse(numStr);
    if (num == null || num <= 0) return null;

    final day = ((num - 1) ~/ 10) + 1;
    final wordSet = await loadWordsForDay(day, isPremium: true);
    if (wordSet != null) {
      for (final w in wordSet.words) {
        if (w.id == wordId) return w;
      }
    }
    return null;
  }

  // â”€â”€ Statistics â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Returns a map of mastery statistics.
  Map<String, int> get masteryStats {
    int newCount = 0;
    int learningCount = 0;
    int reviewingCount = 0;
    int masteredCount = 0;

    for (final wp in _wordBank.values) {
      if (wp.box == 0) {
        newCount++;
        reviewingCount++;
      } else if (wp.box == 1) {
        learningCount++;
      } else if (wp.box == 2) {
        reviewingCount++;
      } else {
        masteredCount++;
      }
    }

    return {
      'new': newCount,
      'learning': learningCount,
      'reviewing': reviewingCount,
      'mastered': masteredCount,
      'total': _wordBank.length,
    };
  }

  // â”€â”€ Reset â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Resets in-memory cached state so learned words do not leak across account sessions,
  /// while preserving persisted progress on disk. Called on user logout / session switch.
  void resetInMemory() {
    _isInitialized = false;
    _userId = null;
    _currentDay = 1;
    _completedDay = 0;
    _streak = 0;
    _longestStreak = 0;
    _totalWordsLearned = 0;
    _lastOpenDate = '';
    _lastCompletedDate = '';
    _unlockedTodayDate = '';
    _unlockedWordLimitToday = freeWordLimit;
    _cachedWordSet = null;
    _wordBank.clear();
    notifyChanged();
  }

  /// Resets all daily words progress on disk. Called on account deletion.
  Future<void> reset() async {
    final currentScopedDayKey = _userKey(_keyCurrentDay);
    final currentScopedCompletedDayKey = _userKey(_keyCompletedDay);
    final currentScopedLastOpenKey = _userKey(_keyLastOpenDate);
    final currentScopedLastCompletedKey = _userKey(_keyLastCompletedDate);
    final currentScopedBankKey = _userKey(_keyWordBank);
    final currentScopedStreakKey = _userKey(_keyStreak);
    final currentScopedLongestKey = _userKey(_keyLongestStreak);
    final currentScopedTotalKey = _userKey(_keyTotalWordsLearned);
    final currentScopedUnlockDateKey = _userKey(_keyUnlockedTodayDate);
    final currentScopedUnlockCapKey = _userKey(_keyUnlockedWordLimitToday);

    resetInMemory();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(currentScopedDayKey);
      await prefs.remove(currentScopedCompletedDayKey);
      await prefs.remove(currentScopedLastOpenKey);
      await prefs.remove(currentScopedLastCompletedKey);
      await prefs.remove(currentScopedBankKey);
      await prefs.remove(currentScopedStreakKey);
      await prefs.remove(currentScopedLongestKey);
      await prefs.remove(currentScopedTotalKey);
      await prefs.remove(currentScopedUnlockDateKey);
      await prefs.remove(currentScopedUnlockCapKey);

      await prefs.remove(_keyCurrentDay);
      await prefs.remove(_keyCompletedDay);
      await prefs.remove(_keyLastOpenDate);
      await prefs.remove(_keyLastCompletedDate);
      await prefs.remove(_keyWordBank);
      await prefs.remove(_keyStreak);
      await prefs.remove(_keyLongestStreak);
      await prefs.remove(_keyTotalWordsLearned);
      await prefs.remove(_keyUnlockedTodayDate);
      await prefs.remove(_keyUnlockedWordLimitToday);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('DailyWordsService: reset failed: $e');
      }
    }
  }

  // â”€â”€ Private helpers â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  String _calculateNextReview(String fromDate, int daysToAdd) {
    final date = DateTime.tryParse(fromDate) ?? DateTime.now();
    final next = date.add(Duration(days: daysToAdd));
    return '${next.year}-${next.month.toString().padLeft(2, '0')}-${next.day.toString().padLeft(2, '0')}';
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bankMap = _wordBank.map(
        (key, value) => MapEntry(key, value.toJson()),
      );
      final bankJson = jsonEncode(bankMap);

      if (_userId != null && _userId!.isNotEmpty) {
        await prefs.setInt(_userKey(_keyCurrentDay), _currentDay);
        await prefs.setInt(_userKey(_keyCompletedDay), _completedDay);
        await prefs.setString(_userKey(_keyLastOpenDate), _lastOpenDate);
        await prefs.setString(
          _userKey(_keyLastCompletedDate),
          _lastCompletedDate,
        );
        await prefs.setInt(_userKey(_keyStreak), _streak);
        await prefs.setInt(_userKey(_keyLongestStreak), _longestStreak);
        await prefs.setInt(_userKey(_keyTotalWordsLearned), _totalWordsLearned);
        await prefs.setString(
          _userKey(_keyUnlockedTodayDate),
          _unlockedTodayDate,
        );
        await prefs.setInt(
          _userKey(_keyUnlockedWordLimitToday),
          _unlockedWordLimitToday,
        );
        await prefs.setString(_userKey(_keyWordBank), bankJson);
      } else {
        await prefs.setInt(_keyCurrentDay, _currentDay);
        await prefs.setInt(_keyCompletedDay, _completedDay);
        await prefs.setString(_keyLastOpenDate, _lastOpenDate);
        await prefs.setString(_keyLastCompletedDate, _lastCompletedDate);
        await prefs.setInt(_keyStreak, _streak);
        await prefs.setInt(_keyLongestStreak, _longestStreak);
        await prefs.setInt(_keyTotalWordsLearned, _totalWordsLearned);
        await prefs.setString(_keyUnlockedTodayDate, _unlockedTodayDate);
        await prefs.setInt(_keyUnlockedWordLimitToday, _unlockedWordLimitToday);
        await prefs.setString(_keyWordBank, bankJson);
      }

      notifyChanged();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('DailyWordsService: persist failed: $e');
      }
    }
  }
}

/// Top-level isolate function for parsing daily word JSON files.
/// Must be a top-level or static function for `compute()`.
DailyWordBatch? _parseWordBatchInIsolate(String jsonString) {
  try {
    if (jsonString.trim().isEmpty) return null;
    final Map<String, dynamic> data = jsonDecode(jsonString);
    return DailyWordBatch.fromJson(data);
  } catch (e) {
    return null;
  }
}
