import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/word_progress.dart';
import 'package:vowl/features/daily_words/presentation/bloc/daily_words_bloc.dart';
import 'package:vowl/features/daily_words/presentation/widgets/word_bank_detail_sheet.dart';
import 'package:vowl/features/daily_words/presentation/widgets/word_bank_header_controls.dart';
import 'package:vowl/features/daily_words/presentation/widgets/word_bank_review_dialog.dart';
import 'package:vowl/features/daily_words/presentation/widgets/word_bank_shimmer.dart';
import 'package:vowl/features/daily_words/presentation/widgets/word_bank_word_tile.dart';

/// Filter categories for the user's personal vocabulary word bank.
enum WordBankFilter { all, today, practice, mastered }

/// Clean-White Swiss Bento `/word-bank` lexicon & spaced-repetition HQ.
class WordBankScreen extends StatefulWidget {
  final String? initialFilter;

  const WordBankScreen({super.key, this.initialFilter});

  @override
  State<WordBankScreen> createState() => _WordBankScreenState();
}

class _WordBankScreenState extends State<WordBankScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;
  late WordBankFilter _currentFilter;
  bool _isOpeningDetail = false;
  DateTime? _lastTtsTime;

  @override
  void initState() {
    super.initState();
    _currentFilter = switch (widget.initialFilter) {
      'today' => WordBankFilter.today,
      'learning' || 'reviewing' || 'practice' => WordBankFilter.practice,
      'mastered' => WordBankFilter.mastered,
      _ => WordBankFilter.all,
    };

    DailyWordsService.changeNotifier.addListener(_reloadWordBank);
    _reloadWordBank();
    _searchController.addListener(_onSearchChanged);
  }

  void _reloadWordBank() {
    if (!mounted) return;
    final authUser = context.read<AuthBloc>().state.user;
    context.read<DailyWordsBloc>().add(
      WordBankLoadRequested(
        query: _searchController.text.trim(),
        isPremium: authUser?.isPremium ?? false,
        userId: authUser?.id,
        skillTier: authUser?.skillTier,
        totalLevelsCompleted: authUser?.totalLevelsCompleted ?? 0,
      ),
    );
  }

  @override
  void dispose() {
    DailyWordsService.changeNotifier.removeListener(_reloadWordBank);
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 220), _reloadWordBank);
  }

  void _hapticSelection() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().selection();
      }
    } catch (_) {}
  }

  Future<void> _playTts(String text) async {
    final now = DateTime.now();
    if (_lastTtsTime != null && now.difference(_lastTtsTime!).inMilliseconds < 350) {
      return;
    }
    _lastTtsTime = now;
    if (!di.sl.isRegistered<TtsService>()) return;
    try {
      final tts = di.sl<TtsService>();
      await tts.stop();
      await tts.speak(text);
    } catch (_) {}
  }

  String _formatLearnedDate(String iso, int box) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return 'Box $box';
    final fmt = DateFormat.yMMMd().format(parsed);
    return 'Added $fmt · Stage $box';
  }

  Future<void> _openDetail(WordProgress progress) async {
    if (_isOpeningDetail) return;
    _isOpeningDetail = true;
    _hapticSelection();
    try {
      final detail = await di.sl<DailyWordsService>().getWordDetails(progress.wordId);
      if (!mounted) return;
      await WordBankDetailSheet.show(
        context,
        progress: progress,
        detail: detail,
        metaDateText: _formatLearnedDate(progress.learnedDate, progress.box),
        onListenWord: () => _playTts(progress.word),
        onListenExample: () {
          if (detail?.example.isNotEmpty ?? false) _playTts(detail!.example);
        },
        onPractice: () => WordBankReviewDialog.show(
          context,
          progress: progress,
          definition: detail?.definition ?? '',
        ),
      );
    } finally {
      _isOpeningDetail = false;
    }
  }

  List<WordProgress> _wordsForCurrentFilter({
    required List<WordProgress> allWords,
    required List<WordProgress> todayWords,
    required List<WordProgress> practiceWords,
    required List<WordProgress> masteredWords,
  }) {
    final base = switch (_currentFilter) {
      WordBankFilter.today => todayWords,
      WordBankFilter.practice => practiceWords,
      WordBankFilter.mastered => masteredWords,
      WordBankFilter.all => allWords,
    };
    final q = _searchController.text.trim().toLowerCase();
    if (q.isEmpty) return base;
    return base.where((w) => w.word.toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final service = di.sl<DailyWordsService>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: tokens.textPrimary),
          onPressed: () => context.canPop() ? context.pop() : context.go(AppRouter.homeRoute),
        ),
        title: Text(
          context.tr('word_bank.title', fallback: 'Word Bank'),
          style: textTheme.titleLarge?.copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w900),
        ),
      ),
      body: BlocBuilder<DailyWordsBloc, DailyWordsState>(
        builder: (context, state) {
          if (state.status == DailyWordsStatus.loading && state.wordBankEntries.isEmpty) {
            return const WordBankShimmerLoading();
          }

          final allWords = state.wordBankEntries;
          final todayWords = service.todayWords;
          final practiceWords = allWords.where((w) => w.box < 3).toList();
          final masteredWords = allWords.where((w) => w.box >= 3).toList();
          final dueWords = service.wordsForReview;
          final visible = _wordsForCurrentFilter(
            allWords: allWords,
            todayWords: todayWords,
            practiceWords: practiceWords,
            masteredWords: masteredWords,
          );

          return CustomScrollView(
            physics: const ClampingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: WordBankHeaderControls(
                  searchController: _searchController,
                  currentFilter: _currentFilter,
                  allCount: allWords.length,
                  todayCount: todayWords.length,
                  practiceCount: practiceWords.length,
                  masteredCount: masteredWords.length,
                  dueCount: dueWords.length,
                  onFilterChanged: (next) { _hapticSelection(); setState(() => _currentFilter = next); },
                  onClearSearch: () { _searchController.clear(); _hapticSelection(); _reloadWordBank(); },
                  onPracticeDue: dueWords.isEmpty ? null : () => _openDetail(dueWords.first),
                ),
              ),
              if (visible.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.menu_book_rounded, size: 42, color: context.isDark ? AppColors.indigo400 : AppColors.indigo600),
                          const SizedBox(height: 10),
                          Text(
                            context.tr('word_bank.empty_title', fallback: 'No words in this view yet'),
                            textAlign: TextAlign.center,
                            softWrap: true,
                            style: textTheme.titleMedium?.copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.tr('word_bank.empty_desc', fallback: 'Complete Daily Words to grow your personal lexicon.'),
                            textAlign: TextAlign.center,
                            softWrap: true,
                            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  sliver: SliverList.builder(
                    itemCount: visible.length,
                    itemBuilder: (_, i) => WordBankWordTile(
                      word: visible[i],
                      subtitle: _formatLearnedDate(visible[i].learnedDate, visible[i].box),
                      onTap: () => _openDetail(visible[i]),
                      onListen: () => _playTts(visible[i].word),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
