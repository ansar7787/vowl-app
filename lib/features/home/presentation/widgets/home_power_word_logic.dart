import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/daily_completion_bus.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_rewards.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';

/// Pure presentation helpers for `HomePowerWordCard` (cloze masking,
/// deterministic 3-choice recall options, and active/remaining word selection).
class HomePowerWordLogic {
  const HomePowerWordLogic._();

  static bool isWordDoneToday(
    String wordId,
    DailyWordsService service,
    Set<String> localLearnedIds,
  ) {
    return localLearnedIds.contains(wordId) ||
        service.isWordLearnedToday(wordId) ||
        service.isWordLearned(wordId);
  }

  /// Picks today's first unlearned word (respecting [localLearnedIds]), or
  /// falls back to the first word if all are completed.
  static DailyWord? pickNextUnlearnedWord(
    DailyWordSet? wordSet,
    DailyWordsService service, {
    Set<String> localLearnedIds = const {},
  }) {
    if (wordSet == null || wordSet.words.isEmpty) return null;
    for (final word in wordSet.words) {
      if (!isWordDoneToday(word.id, service, localLearnedIds)) {
        return word;
      }
    }
    return null;
  }

  /// Finds [wordId] in [wordSet] when staying on a newly solved word until
  /// the learner taps `Next Word ›`, falling back cleanly to the first unlearned word.
  static DailyWord? resolveDisplayedWord(
    DailyWordSet? wordSet,
    DailyWordsService service, {
    String? pinnedWordId,
    Set<String> localLearnedIds = const {},
  }) {
    if (wordSet == null || wordSet.words.isEmpty) return null;
    if (pinnedWordId != null) {
      for (final word in wordSet.words) {
        if (word.id == pinnedWordId) return word;
      }
    }
    return pickNextUnlearnedWord(
          wordSet,
          service,
          localLearnedIds: localLearnedIds,
        ) ??
        wordSet.words.first;
  }

  /// Counts how many words in [wordSet] are completed today, clamped to 10.
  static int learnedTodayCount(
    DailyWordSet? wordSet,
    DailyWordsService service, {
    Set<String> localLearnedIds = const {},
  }) {
    if (wordSet == null || wordSet.words.isEmpty) return 0;
    var count = 0;
    for (final word in wordSet.words) {
      if (isWordDoneToday(word.id, service, localLearnedIds)) count++;
    }
    return count.clamp(0, DailyWordsService.premiumWordLimit);
  }

  /// Resolves today's unlocked daily word cap (`5 -> 7 -> 9 -> 10` for free
  /// users, full set for Premium or small <=5 sets).
  static int unlockedWordCap({
    required DailyWordSet? wordSet,
    required DailyWordsService? service,
    required bool isPremium,
  }) {
    if (wordSet == null || wordSet.words.isEmpty) {
      return DailyWordsService.premiumWordLimit;
    }
    final total = wordSet.words.length;
    if (isPremium ||
        (service?.isTodayCompleted ?? false) ||
        total <= DailyWordsService.freeWordLimit) {
      return total;
    }
    final cap = service?.unlockedWordLimitToday ?? DailyWordsService.freeWordLimit;
    return cap.clamp(DailyWordsService.freeWordLimit, total);
  }

  /// Copy descriptors for the 3 progressive daily-word ad gates (5/7/9).
  static ({
    String titleKey,
    String titleFallback,
    String watchKey,
    String watchFallback,
    String nextLockKey,
    String nextLockFallback,
  }) gateCopy(int unlockedCap) {
    if (unlockedCap <= DailyWordsService.freeWordLimit) {
      return (
        titleKey: 'home.power_word_gate1_title',
        titleFallback: '5/10 Done · Unlock 6–7',
        watchKey: 'home.power_word_watch_ad_cta',
        watchFallback: 'Watch Ad',
        nextLockKey: 'home.power_word_unlock_6_7',
        nextLockFallback: 'Unlock 6–7 ›',
      );
    }
    if (unlockedCap <= 7) {
      return (
        titleKey: 'home.power_word_gate2_title',
        titleFallback: '7/10 Done · Unlock 8–9',
        watchKey: 'home.power_word_watch_ad_cta',
        watchFallback: 'Watch Ad',
        nextLockKey: 'home.power_word_unlock_8_9',
        nextLockFallback: 'Unlock 8–9 ›',
      );
    }
    return (
      titleKey: 'home.power_word_gate3_title',
      titleFallback: '9/10 Done · Unlock #10',
      watchKey: 'home.power_word_watch_ad_cta',
      watchFallback: 'Watch Ad',
      nextLockKey: 'home.power_word_unlock_10',
      nextLockFallback: 'Unlock #10 ›',
    );
  }

  /// Masks [word.word] case-insensitively inside [word.example] for cloze recall.
  static String formatClozePrompt(DailyWord word) {
    final example = word.example.trim();
    if (example.isEmpty) return '';
    final pattern = RegExp(
      '\\b${RegExp.escape(word.word)}\\b',
      caseSensitive: false,
    );
    return example.replaceAll(pattern, '____');
  }

  /// Returns 3 non-repetitive recall choices (target + 2 distractors) avoiding
  /// previously solved words so later words cannot be solved by elimination.
  static List<String> buildQuizOptions(
    DailyWord target,
    DailyWordSet wordSet, {
    Set<String> solvedIds = const {},
  }) {
    final words = wordSet.words;
    if (words.length < 3) return const [];
    final targetLower = target.word.toLowerCase();
    final targetIdx = words.indexWhere((w) => w.id == target.id);
    final baseIdx = targetIdx >= 0 ? targetIdx : 0;

    final unlearned = <DailyWord>[];
    final previouslySeen = <DailyWord>[];
    final seenWords = <String>{targetLower};
    for (var offset = 1; offset < words.length; offset++) {
      final candidate = words[(baseIdx + offset) % words.length];
      final key = candidate.word.toLowerCase();
      if (!seenWords.add(key)) continue;
      if (solvedIds.contains(candidate.id)) {
        previouslySeen.add(candidate);
      } else {
        unlearned.add(candidate);
      }
    }
    final ranked = <DailyWord>[
      ...unlearned.where((w) => w.partOfSpeech.toLowerCase() == target.partOfSpeech.toLowerCase()),
      ...unlearned.where((w) => w.partOfSpeech.toLowerCase() != target.partOfSpeech.toLowerCase()),
      ...previouslySeen.where((w) => w.partOfSpeech.toLowerCase() == target.partOfSpeech.toLowerCase()),
      ...previouslySeen.where((w) => w.partOfSpeech.toLowerCase() != target.partOfSpeech.toLowerCase()),
    ];
    if (ranked.length < 2) return const [];

    final seed = wordSet.day * 131 + target.word.length * 17 + baseIdx;
    final pickA = ranked[0].word;
    final secondIdx = ranked.length > 2 ? (1 + (seed % (ranked.length - 1).clamp(1, ranked.length))) : 1;
    final pickB = ranked[secondIdx].word;

    final options = <String>[pickA, target.word, pickB];
    final shift = seed % 3;
    return <String>[
      options[shift],
      options[(shift + 1) % 3],
      options[(shift + 2) % 3],
    ];
  }

  /// Triggers a Rewarded Ad via [AdService] to unlock the next daily words tier.
  static Future<bool> unlockNextTierViaAd({
    required BuildContext context,
    required DailyWordsService? service,
    required bool isPremium,
  }) async {
    if (service == null) return false;
    if (isPremium) {
      await service.unlockNextAdTierToday();
      return true;
    }
    if (!di.sl.isRegistered<AdService>()) return false;
    final completer = Completer<bool>();
    bool earned = false;
    Future<void>? unlockFuture;
    await di.sl<AdService>().showRewardedAd(
      context: context,
      isPremium: false,
      onUserEarnedReward: (_) {
        earned = true;
        unlockFuture = service.unlockNextAdTierToday();
        if (!completer.isCompleted) completer.complete(true);
      },
      onDismissed: () {
        if (!completer.isCompleted) completer.complete(earned);
      },
    );
    final unlocked = await completer.future;
    if (unlockFuture != null) await unlockFuture;
    return unlocked;
  }

  /// Persists [word] via [service.markWordLearned] and completes the daily
  /// session cleanly (including XP/coin rewards) when the last word is solved.
  static Future<void> persistSolveAndSync({
    required DailyWordsService service,
    required DailyWord word,
    required DailyWordSet? wordSet,
    required bool firstTry,
    required Set<String> localLearnedIds,
  }) async {
    await service.markWordLearned(word, mastered: firstTry);
    final allDoneNow =
        wordSet != null &&
        wordSet.words.isNotEmpty &&
        !service.isTodayCompleted &&
        pickNextUnlearnedWord(
              wordSet,
              service,
              localLearnedIds: localLearnedIds,
            ) ==
            null;

    if (allDoneNow) {
      await service.completeDailySession();
      DailyCompletionBus.notifyCompleted();
      final completedDay = service.completedDay > 0 ? service.completedDay : service.currentDay;
      if (di.sl.isRegistered<UpdateUserRewards>()) {
        try {
          await di.sl<UpdateUserRewards>().call(UpdateUserRewardsParams(gameType: 'daily_words', xpIncrease: 5, coinIncrease: 10, level: completedDay));
          if (di.sl.isRegistered<AuthBloc>()) {
            di.sl<AuthBloc>().add(AuthLevelCompletedOptimistic(gameType: 'daily_words', level: completedDay, xp: 5, coins: 10));
          }
        } catch (_) {}
      }
    }
    DailyWordsService.notifyChanged();
  }

  /// Plays selection haptic + TTS pronunciation (normal, true 0.3x slow, or locale).
  static void speakWord(String word, {bool slow = false, String? locale}) {
    triggerSelection();
    if (!di.sl.isRegistered<TtsService>()) return;
    final tts = di.sl<TtsService>();
    unawaited(tts.stop());
    tts.speak(word, rate: slow ? 0.3 : null, locale: locale);
  }

  static void triggerSelection() {
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
  }

  /// Plays tactile + audio feedback for an inline Power Word cloze tap.
  static void playChoiceFeedback({required bool correct}) {
    if (di.sl.isRegistered<HapticService>()) {
      correct ? di.sl<HapticService>().success() : di.sl<HapticService>().light();
    }
    if (di.sl.isRegistered<SoundService>()) {
      correct ? di.sl<SoundService>().playCorrect(comboStep: 1) : di.sl<SoundService>().playSoftWrong();
    }
  }
}
