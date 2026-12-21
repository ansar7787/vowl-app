import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_logic.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_parts.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_slots.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_translate.dart';

/// Full-width Clean-White Swiss Bento Daily Power Word + Audio + Persistent Recall
/// (`DailyWordsService.markWordLearned`) + `Next Word ›` + Leitner rescue card.
class HomePowerWordCard extends StatefulWidget {
  final UserEntity user;

  const HomePowerWordCard({super.key, required this.user});

  @override
  State<HomePowerWordCard> createState() => _HomePowerWordCardState();
}

class _HomePowerWordCardState extends State<HomePowerWordCard> {
  DailyWordsService? get _service => di.sl.isRegistered<DailyWordsService>()
      ? di.sl<DailyWordsService>()
      : null;

  DailyWordSet? _wordSet;
  bool _isLoading = false;
  bool _isUnlockingAd = false;
  bool _solved = false;
  bool _revealed = false;
  String? _activeWordId;
  PowerWordTranslationData? _translation;
  bool _showingTranslated = false;
  bool _isTranslating = false;
  final Set<String> _wrongOptions = {};
  final Set<String> _learnedLocalIds = {};

  @override
  void initState() {
    super.initState();
    DailyWordsService.changeNotifier.addListener(_syncFromService);
    _syncFromService();
    _loadWordsIfMissing();
  }

  void _resetActiveState({String? nextWordId, bool solved = false, bool clearLocal = false}) {
    _solved = solved;
    _revealed = false;
    _translation = null;
    _showingTranslated = false;
    _wrongOptions.clear();
    if (clearLocal) _learnedLocalIds.clear();
    _activeWordId = nextWordId;
  }

  @override
  void didUpdateWidget(covariant HomePowerWordCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) {
      _wordSet = null;
      _isTranslating = false;
      _resetActiveState(clearLocal: true);
      _service?.resetInMemory();
      _loadWordsIfMissing(forceReload: true);
    } else if (oldWidget.user.isPremium != widget.user.isPremium ||
        oldWidget.user.skillTier != widget.user.skillTier ||
        oldWidget.user.totalLevelsCompleted != widget.user.totalLevelsCompleted) {
      _learnedLocalIds.clear();
      _loadWordsIfMissing(forceReload: true);
    }
  }

  @override
  void dispose() { DailyWordsService.changeNotifier.removeListener(_syncFromService); super.dispose(); }

  void _syncFromService() {
    if (!mounted) return;
    final service = _service;
    if (service?.activeUserId != null && service!.activeUserId != widget.user.id) return;
    final nextSet = service?.todaysWords;
    if (_solved && _activeWordId != null) {
      if (_wordSet != nextSet) setState(() => _wordSet = nextSet);
      return;
    }
    final nextWord = service != null ? HomePowerWordLogic.pickNextUnlearnedWord(nextSet, service, localLearnedIds: _learnedLocalIds) : null;
    if (_wordSet == nextSet && nextWord?.id == _activeWordId) return;
    setState(() {
      _wordSet = nextSet;
      if (nextWord?.id != _activeWordId) _resetActiveState(nextWordId: nextWord?.id);
    });
  }

  Future<void> _loadWordsIfMissing({bool forceReload = false}) async {
    final service = _service;
    if (service == null) return;
    final targetUserId = widget.user.id;
    final userMismatch = service.activeUserId != targetUserId;
    if ((!service.isInitialized || userMismatch) && _wordSet == null && mounted) setState(() => _isLoading = true);
    if (forceReload || !service.isInitialized || userMismatch) {
      try { await service.init(userId: targetUserId, skillTier: widget.user.skillTier, totalLevelsCompleted: widget.user.totalLevelsCompleted); } catch (_) {}
    }
    if (!mounted || widget.user.id != targetUserId) return;
    if (!forceReload && !userMismatch && service.todaysWords != null) {
      if (_isLoading) setState(() { _wordSet = service.todaysWords; _isLoading = false; });
      return;
    }
    if (!_isLoading) setState(() => _isLoading = true);
    final loaded = await service.loadTodaysWords(isPremium: widget.user.isPremium);
    if (!mounted || widget.user.id != targetUserId) return;
    final resolvedSet = loaded ?? service.todaysWords;
    final nextWord = HomePowerWordLogic.pickNextUnlearnedWord(resolvedSet, service, localLearnedIds: _learnedLocalIds);
    setState(() { _wordSet = resolvedSet; _activeWordId ??= nextWord?.id; _isLoading = false; });
  }

  Future<void> _persistWord(DailyWordsService service, DailyWord word, bool firstTry) async {
    try { await HomePowerWordLogic.persistSolveAndSync(service: service, word: word, wordSet: _wordSet ?? service.todaysWords, firstTry: firstTry, localLearnedIds: _learnedLocalIds); } catch (_) {}
  }

  void _handleChoiceTap(String choice, DailyWord target) {
    if (choice.toLowerCase() == target.word.toLowerCase()) {
      HomePowerWordLogic.playChoiceFeedback(correct: true);
      final firstTry = _wrongOptions.isEmpty;
      final service = _service;
      setState(() { _solved = true; _activeWordId = target.id; _learnedLocalIds.add(target.id); _wrongOptions.clear(); });
      if (service != null) unawaited(_persistWord(service, target, firstTry));
      return;
    }
    HomePowerWordLogic.playChoiceFeedback(correct: false);
    setState(() => _wrongOptions.add(choice));
  }

  void _advanceToNextWord() {
    final service = _service;
    final wordSet = _wordSet ?? service?.todaysWords;
    if (service == null || wordSet == null) return;
    HomePowerWordLogic.triggerSelection();
    final nextWord = HomePowerWordLogic.pickNextUnlearnedWord(wordSet, service, localLearnedIds: _learnedLocalIds);
    setState(() => _resetActiveState(nextWordId: nextWord?.id));
  }

  Future<void> _handleWatchAdUnlock() async {
    if (_isUnlockingAd) return;
    setState(() => _isUnlockingAd = true);
    final unlocked = await HomePowerWordLogic.unlockNextTierViaAd(context: context, service: _service, isPremium: widget.user.isPremium);
    if (!mounted) return;
    final service = _service;
    final wordSet = _wordSet ?? service?.todaysWords;
    final nextWord = unlocked && service != null ? HomePowerWordLogic.pickNextUnlearnedWord(wordSet, service, localLearnedIds: _learnedLocalIds) : null;
    setState(() { _isUnlockingAd = false; if (unlocked) _resetActiveState(nextWordId: nextWord?.id); });
  }

  void _openDailyWords() => context.push(AppRouter.dailyWordsRoute);
  void _openPremium() => context.push(AppRouter.premiumRoute);
  void _speak(DailyWord? word, {bool slow = false}) { if (word != null) HomePowerWordLogic.speakWord(word.word, slow: slow); }

  void _speakClue(DailyWord? word) {
    if (word == null) return;
    final tr = _showingTranslated && _translation?.wordId == word.id ? _translation : null;
    HomePowerWordLogic.speakWord(tr != null && tr.definition.isNotEmpty ? tr.definition : word.definition, locale: tr?.locale);
  }

  void _speakTranslated(DailyWord? word, bool canReveal) {
    if (word == null || _translation?.wordId != word.id) return;
    final tr = _translation!;
    HomePowerWordLogic.speakWord(canReveal && tr.word.isNotEmpty ? tr.word : tr.definition, locale: tr.locale);
  }

  Future<void> _toggleTranslate(DailyWord? word) async {
    if (word == null || _isTranslating) return;
    final targetUserId = widget.user.id;
    if (_translation?.wordId == word.id) { HomePowerWordLogic.triggerSelection(); setState(() => _showingTranslated = !_showingTranslated); return; }
    setState(() => _isTranslating = true);
    final res = await HomePowerWordTranslateHelper.translateWord(context: context, word: word, isPremium: widget.user.isPremium);
    if (!mounted || widget.user.id != targetUserId) return;
    setState(() {
      _isTranslating = false;
      if (res != null && res.wordId == word.id) { _translation = res; _showingTranslated = true; }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final service = _service;
    final wordSet = _wordSet ?? service?.todaysWords;
    final isTodayCompleted = service?.isTodayCompleted ?? false;
    final dueCount = service?.wordsForReview.length ?? 0;
    final doneCount = service != null ? HomePowerWordLogic.learnedTodayCount(wordSet, service, localLearnedIds: _learnedLocalIds) : 0;
    final remainingWord = service != null ? HomePowerWordLogic.pickNextUnlearnedWord(wordSet, service, localLearnedIds: _learnedLocalIds) : null;
    final activeWord = service != null
        ? HomePowerWordLogic.resolveDisplayedWord(wordSet, service, pinnedWordId: _solved ? _activeWordId : null, localLearnedIds: _learnedLocalIds)
        : (wordSet != null && wordSet.words.isNotEmpty ? wordSet.words.first : null);
    final showDoneState = isTodayCompleted || (wordSet != null && wordSet.words.isNotEmpty && !_solved && remainingWord == null);
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldInk = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final amberInk = isDark ? AppColors.amber400 : AppColors.amber600;
    final totalCount = (wordSet?.words.isNotEmpty ?? false) ? wordSet!.words.length : DailyWordsService.premiumWordLimit;
    final headerDoneCount = isTodayCompleted ? totalCount : doneCount;
    final allDone = totalCount > 0 && (isTodayCompleted || doneCount >= totalCount);
    final unlockedCap = HomePowerWordLogic.unlockedWordCap(wordSet: wordSet, service: service, isPremium: widget.user.isPremium);
    final isNextBlockedByAd = !widget.user.isPremium && !isTodayCompleted && remainingWord != null && doneCount >= unlockedCap;
    final isAdGateBlocked = isNextBlockedByAd && !_solved && wordSet != null;
    final solvedIds = <String>{
      ..._learnedLocalIds,
      if (service != null && wordSet != null)
        for (final w in wordSet.words)
          if (HomePowerWordLogic.isWordDoneToday(w.id, service, _learnedLocalIds)) w.id,
    };

    return VowlBentoCard(
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          PowerWordHeaderRow(
            badgeLabel: context.tr('home.power_word_badge', fallback: 'DAILY WORD'),
            countLabel: '$headerDoneCount/$totalCount',
            deckLabel: context.tr('home.power_word_deck_cta', fallback: 'Full Deck ›'),
            allDone: allDone,
            isLocked: isAdGateBlocked,
            indigoInk: indigoInk,
            emeraldInk: emeraldInk,
            amberInk: amberInk,
            onOpenDailyWords: _openDailyWords,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 7),
            child: PowerWordContentSlot(
              isLoading: _isLoading,
              showDoneState: showDoneState,
              isAdGateBlocked: isAdGateBlocked,
              isUnlockingAd: _isUnlockingAd,
              isNextBlockedByAd: isNextBlockedByAd,
              unlockedCap: unlockedCap,
              wordSet: wordSet,
              activeWord: activeWord,
              solvedIds: solvedIds,
              solved: _solved,
              revealed: _revealed,
              hasNextWord: remainingWord != null,
              doneCount: doneCount,
              totalCount: totalCount,
              wrongOptions: _wrongOptions,
              translationState: PowerWordTranslationUiState(data: _translation, showingTranslated: _showingTranslated, isTranslating: _isTranslating),
              indigoInk: indigoInk,
              emeraldInk: emeraldInk,
              amberInk: amberInk,
              onOpenDailyWords: _openDailyWords,
              onSpeakClue: () => _speakClue(activeWord),
              onSpeakNormal: () => _speak(activeWord),
              onSpeakSlow: () => _speak(activeWord, slow: true),
              onToggleTranslate: () => _toggleTranslate(activeWord),
              onSpeakTranslated: () => _speakTranslated(activeWord, _solved || wordSet!.words.length < 3),
              onChoiceTap: (c) { if (activeWord != null) _handleChoiceTap(c, activeWord); },
              onReveal: () => setState(() => _revealed = true),
              onNextWord: _advanceToNextWord,
              onWatchAd: _handleWatchAdUnlock,
              onGoPremium: _openPremium,
            ),
          ),
          if (dueCount > 0) PowerWordLeitnerBar(dueCount: dueCount, amberInk: amberInk),
        ],
      ),
    );
  }
}
