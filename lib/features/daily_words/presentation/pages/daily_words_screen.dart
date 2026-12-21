import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/daily_words/presentation/bloc/daily_words_bloc.dart';
import 'package:vowl/features/daily_words/presentation/helpers/daily_words_helper.dart';
import 'package:vowl/features/daily_words/presentation/widgets/daily_words_active_body.dart';
import 'package:vowl/features/daily_words/presentation/widgets/daily_words_complete_view.dart';
import 'package:vowl/features/daily_words/presentation/widgets/daily_words_header_bar.dart';
import 'package:vowl/features/daily_words/presentation/widgets/word_bank_shimmer.dart';

/// Clean-White Swiss Bento `/daily-words` flashcard learning session.
class DailyWordsScreen extends StatefulWidget {
  const DailyWordsScreen({super.key});

  @override
  State<DailyWordsScreen> createState() => _DailyWordsScreenState();
}

class _DailyWordsScreenState extends State<DailyWordsScreen> {
  final ValueNotifier<bool> _isFlipped = ValueNotifier(false);
  final ScrollController _cardScrollController = ScrollController();
  final ValueNotifier<int> _unlockedUpToIndex = ValueNotifier(4);
  final ValueNotifier<bool> _translationUnlocked = ValueNotifier(false);
  final ValueNotifier<bool> _isTranslating = ValueNotifier(false);
  final ValueNotifier<String?> _translatedWord = ValueNotifier(null);
  final ValueNotifier<String?> _translatedDef = ValueNotifier(null);
  final ValueNotifier<String?> _translatedEx = ValueNotifier(null);
  String? _targetLocale;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    final authUser = context.read<AuthBloc>().state.user;
    final isPremium = authUser?.isPremium ?? false;
    _translationUnlocked.value = isPremium;

    final service = di.sl<DailyWordsService>();
    final blocState = context.read<DailyWordsBloc>().state;
    _unlockedUpToIndex.value = DailyWordsHelper.resolveInitialCap(
      service: service,
      isPremium: isPremium,
      isSessionDone: blocState.isSessionDone,
      currentIndex: blocState.currentIndex,
    );

    context.read<DailyWordsBloc>().add(
      DailyWordsLoadRequested(
        isPremium: isPremium,
        userId: authUser?.id,
        skillTier: authUser?.skillTier,
        totalLevelsCompleted: authUser?.totalLevelsCompleted ?? 0,
      ),
    );
    unawaited(_preWarmAudio());
  }

  Future<void> _preWarmAudio() async {
    try {
      if (di.sl.isRegistered<TtsService>()) await di.sl<TtsService>().preWarm();
      if (di.sl.isRegistered<TranslationService>()) {
        final code = await di.sl<TranslationService>().getTargetLanguageBcpCode();
        if (code != null && code.isNotEmpty) _targetLocale = code;
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    if (di.sl.isRegistered<TtsService>()) di.sl<TtsService>().stop();
    _isFlipped.dispose();
    _cardScrollController.dispose();
    _unlockedUpToIndex.dispose();
    _translationUnlocked.dispose();
    _isTranslating.dispose();
    _translatedWord.dispose();
    _translatedDef.dispose();
    _translatedEx.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    if (_isBusy) return;
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    _isFlipped.value = !_isFlipped.value;
  }

  Future<void> _advanceWithWord(DailyWord word, {required bool learned}) async {
    if (_isBusy) return;
    final bloc = context.read<DailyWordsBloc>();
    final isPremium = context.read<AuthBloc>().state.user?.isPremium ?? false;
    final allowed = await DailyWordsHelper.ensureGateUnlocked(
      context,
      currentIndex: bloc.state.currentIndex,
      isPremium: isPremium,
      unlockedUpToIndex: _unlockedUpToIndex,
    );
    if (!allowed || !mounted) return;

    _isBusy = true;
    if (di.sl.isRegistered<HapticService>()) {
      learned ? di.sl<HapticService>().success() : di.sl<HapticService>().light();
    }
    final service = di.sl<DailyWordsService>();
    if (service.isWordLearned(word.id)) {
      bloc.add(DailyWordReviewed(wordId: word.id, correct: learned, promoteToMastered: learned));
    } else {
      bloc.add(learned ? DailyWordMarkedLearned(word, mastered: true) : DailyWordMarkedReviewLater(word));
    }
    if (_cardScrollController.hasClients) _cardScrollController.jumpTo(0);
    _isFlipped.value = false;
    _translatedWord.value = null;
    _translatedDef.value = null;
    _translatedEx.value = null;
    _translationUnlocked.value = _translationUnlocked.value || isPremium;
    bloc.add(const DailyWordNextRequested());
    _isBusy = false;
  }

  void _handleBack(DailyWordsState state) {
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRouter.homeRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiOverlayStyle(isDark: context.isDark),
      child: BlocBuilder<DailyWordsBloc, DailyWordsState>(
        builder: (context, state) {
          final isComplete =
              state.isSessionDone || state.status == DailyWordsStatus.sessionComplete;
          final word = state.currentWord;
          final title = state.cycle > 1
              ? 'Cycle ${state.cycle} · Lesson ${state.effectiveDay}'
              : context.tr(
                  'home.level_label_short',
                  args: ['${state.currentDay}'],
                  fallback: 'Lesson ${state.currentDay}',
                );

          return Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            body: SafeArea(
              child: Column(
                children: [
                  DailyWordsHeaderBar(
                    title: title,
                    currentIndex: state.currentIndex,
                    totalWords: isComplete ? 0 : state.totalWords,
                    canGoPrevious: state.canGoPrevious && !isComplete,
                    onBack: () => _handleBack(state),
                    onPrevious: () {
                      _isFlipped.value = false;
                      _translatedWord.value = null;
                      _translatedDef.value = null;
                      _translatedEx.value = null;
                      context.read<DailyWordsBloc>().add(
                        const DailyWordPreviousRequested(),
                      );
                    },
                  ),
                  Expanded(
                    child: state.status == DailyWordsStatus.loading
                        ? const DailyWordsShimmerLoading()
                        : (isComplete
                              ? DailyWordsCompleteView(
                                  learnedCount: state.learnedThisSession.length,
                                  reviewCount: state.reviewedThisSession.length,
                                  totalWords: state.totalWords,
                                  onOpenWordBank: () =>
                                      context.push(AppRouter.wordBankRoute),
                                  onRestart: () {
                                    _isFlipped.value = false;
                                    context.read<DailyWordsBloc>().add(
                                      const DailySessionRestartRequested(),
                                    );
                                  },
                                  onDone: () => _handleBack(state),
                                )
                              : (word == null
                                    ? Center(
                                        child: Text(
                                          state.errorMessage ?? 'No words loaded today.',
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
                                        ),
                                      )
                                    : ListenableBuilder(
                                        listenable: Listenable.merge([
                                          _isFlipped,
                                          _isTranslating,
                                          _translatedWord,
                                          _translatedDef,
                                          _translatedEx,
                                        ]),
                                        builder: (context, _) => DailyWordsActiveBody(
                                          word: word,
                                          isFront: !_isFlipped.value,
                                          reduceMotion: reduceMotion,
                                          isTranslating: _isTranslating.value,
                                          translatedWord: _translatedWord.value,
                                          translatedDefinition: _translatedDef.value,
                                          translatedExample: _translatedEx.value,
                                          scrollController: _cardScrollController,
                                          onToggleFlip: _toggleFlip,
                                          onSpeakWord: () =>
                                              DailyWordsHelper.speakWord(word.word),
                                          onSpeakSlow: () =>
                                              DailyWordsHelper.speakWord(word.word, rate: 0.3),
                                          onSpeakExample: () =>
                                              DailyWordsHelper.speakWord(word.example),
                                          onSpeakTranslatedWord: _translatedWord.value != null
                                              ? () => DailyWordsHelper.speakWord(_translatedWord.value!, locale: _targetLocale)
                                              : null,
                                          onSpeakTranslatedDef: _translatedDef.value != null
                                              ? () => DailyWordsHelper.speakWord(_translatedDef.value!, locale: _targetLocale)
                                              : null,
                                          onSpeakTranslatedExample: _translatedEx.value != null
                                              ? () => DailyWordsHelper.speakWord(_translatedEx.value!, locale: _targetLocale)
                                              : null,
                                          onTranslate: () => DailyWordsHelper.translateWordCard(
                                            context: context,
                                            word: word,
                                            isAlreadyUnlocked: _translationUnlocked.value,
                                            translationUnlocked: _translationUnlocked,
                                            isTranslating: _isTranslating,
                                            translatedWord: _translatedWord,
                                            translatedDefinition: _translatedDef,
                                            translatedExample: _translatedEx,
                                            onTargetLocaleResolved: (c) => _targetLocale = c,
                                          ),
                                          onReviewLater: () =>
                                              _advanceWithWord(word, learned: false),
                                          onGotIt: () =>
                                              _advanceWithWord(word, learned: true),
                                        ),
                                      ))),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
