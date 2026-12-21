import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' show RewardItem;
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/daily_words/domain/entities/word_progress.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_card.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_logic.dart';

class MockDailyWordsService extends Mock implements DailyWordsService {}

class MockTtsService extends Mock implements TtsService {}

class MockHapticService extends Mock implements HapticService {}

class MockSoundService extends Mock implements SoundService {}

class MockLocaleService extends Mock implements LocaleService {}

class MockAdService extends Mock implements AdService {}

class MockTranslationService extends Mock implements TranslationService {}

class _FakeDailyWord extends Fake implements DailyWord {}

class _FakeBuildContext extends Fake implements BuildContext {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockDailyWordsService mockService;
  late MockTtsService mockTts;
  late MockHapticService mockHaptic;
  late MockSoundService mockSound;
  late MockLocaleService mockLocale;
  late MockAdService mockAdService;
  late MockTranslationService mockTranslation;
  late List<String> pushedRoutes;

  const word1 = DailyWord(
    id: 'w1',
    word: 'articulate',
    phonetic: '/ɑːrˈtɪk.jə.lət/',
    partOfSpeech: 'adjective',
    definition: 'Able to speak clearly and expressively.',
    example: 'She was remarkably articulate during the panel.',
    difficulty: 2,
    frequencyRank: 320,
  );
  const word2 = DailyWord(
    id: 'w2',
    word: 'concise',
    phonetic: '/kənˈsaɪs/',
    partOfSpeech: 'adjective',
    definition: 'Brief yet comprehensive.',
    example: 'Write a concise project update.',
    difficulty: 2,
    frequencyRank: 410,
  );
  const word3 = DailyWord(
    id: 'w3',
    word: 'resilient',
    phonetic: '/rɪˈzɪl.i.ənt/',
    partOfSpeech: 'adjective',
    definition: 'Quick to recover from difficulties.',
    example: 'The team remained resilient under pressure.',
    difficulty: 2,
    frequencyRank: 515,
  );

  const threeWordSet = DailyWordSet(
    day: 1,
    theme: 'Core',
    words: [word1, word2, word3],
  );

  setUpAll(() {
    registerFallbackValue(_FakeDailyWord());
    registerFallbackValue(_FakeBuildContext());
  });

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    pushedRoutes = [];
    mockService = MockDailyWordsService();
    mockTts = MockTtsService();
    mockHaptic = MockHapticService();
    mockSound = MockSoundService();
    mockLocale = MockLocaleService();
    mockAdService = MockAdService();
    mockTranslation = MockTranslationService();

    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer((inv) {
      final fallback = inv.namedArguments[#fallback] as String?;
      final key = inv.positionalArguments.first as String;
      final args = inv.namedArguments[#args] as List<String>?;
      var out = fallback ?? key;
      if (args != null) {
        for (final arg in args) {
          out = out.replaceFirst('{}', arg);
        }
      }
      return out;
    });
    initLocaleServiceReference(mockLocale);

    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(
      () => mockTts.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockTts.speakComparison(any())).thenAnswer((_) async {});
    when(() => mockTts.preWarm(locale: any(named: 'locale')))
        .thenAnswer((_) async {});
    when(() => mockTranslation.isLanguageConfigured())
        .thenAnswer((_) async => true);
    when(() => mockTranslation.isTargetModelDownloaded())
        .thenAnswer((_) async => true);
    when(() => mockTranslation.getTargetLanguageBcpCode())
        .thenAnswer((_) async => 'hi-IN');
    when(() => mockTranslation.translate(any()))
        .thenAnswer((inv) async => '[HI] ${inv.positionalArguments.first}');
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockSound.playSoftWrong()).thenAnswer((_) async {});
    when(
      () => mockSound.playCorrect(comboStep: any(named: 'comboStep')),
    ).thenAnswer((_) async {});

    when(() => mockService.isInitialized).thenReturn(true);
    when(() => mockService.activeUserId).thenReturn('u_pw');
    when(() => mockService.currentDay).thenReturn(1);
    when(() => mockService.completedDay).thenReturn(0);
    when(
      () => mockService.init(
        userId: any(named: 'userId'),
        skillTier: any(named: 'skillTier'),
        totalLevelsCompleted: any(named: 'totalLevelsCompleted'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockService.completeDailySession()).thenAnswer((_) async {});
    when(() => mockService.todaysWords).thenReturn(threeWordSet);
    when(() => mockService.isTodayCompleted).thenReturn(false);
    when(() => mockService.unlockedWordLimitToday).thenReturn(5);
    when(() => mockService.unlockNextAdTierToday()).thenAnswer((_) async => 7);
    when(() => mockService.wordsForReview).thenReturn(const []);
    when(() => mockService.isWordLearnedToday(any())).thenReturn(false);
    when(() => mockService.isWordLearned(any())).thenReturn(false);
    when(
      () => mockService.loadTodaysWords(isPremium: any(named: 'isPremium')),
    ).thenAnswer((_) async => threeWordSet);
    when(
      () => mockService.markWordLearned(any(), mastered: any(named: 'mastered')),
    ).thenAnswer((_) async {});

    for (final unregister in [
      () {
        if (di.sl.isRegistered<DailyWordsService>()) {
          di.sl.unregister<DailyWordsService>();
        }
      },
      () {
        if (di.sl.isRegistered<TtsService>()) di.sl.unregister<TtsService>();
      },
      () {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl.unregister<HapticService>();
        }
      },
      () {
        if (di.sl.isRegistered<SoundService>()) di.sl.unregister<SoundService>();
      },
      () {
        if (di.sl.isRegistered<AdService>()) di.sl.unregister<AdService>();
      },
      () {
        if (di.sl.isRegistered<TranslationService>()) {
          di.sl.unregister<TranslationService>();
        }
      },
    ]) {
      unregister();
    }
    di.sl.registerSingleton<DailyWordsService>(mockService);
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
    di.sl.registerSingleton<AdService>(mockAdService);
    di.sl.registerSingleton<TranslationService>(mockTranslation);
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<DailyWordsService>()) {
      di.sl.unregister<DailyWordsService>();
    }
    if (di.sl.isRegistered<TtsService>()) di.sl.unregister<TtsService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<SoundService>()) di.sl.unregister<SoundService>();
    if (di.sl.isRegistered<AdService>()) di.sl.unregister<AdService>();
    if (di.sl.isRegistered<TranslationService>()) {
      di.sl.unregister<TranslationService>();
    }
  });

  Widget wrap({
    UserEntity user = const UserEntity(id: 'u_pw', email: 'pw@vowl.app'),
    ThemeData? theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
    TextDirection direction = TextDirection.ltr,
  }) {
    final router = GoRouter(
      initialLocation: '/test',
      routes: [
        GoRoute(
          path: '/test',
          builder: (_, _) => Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: HomePowerWordCard(user: user),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.dailyWordsRoute,
          builder: (_, _) {
            pushedRoutes.add(AppRouter.dailyWordsRoute);
            return const Scaffold(body: Text('Daily Words Deck'));
          },
        ),
        GoRoute(
          path: AppRouter.wordBankRoute,
          builder: (_, state) {
            pushedRoutes.add(state.uri.toString());
            return const Scaffold(body: Text('Word Bank Review'));
          },
        ),
        GoRoute(
          path: AppRouter.premiumRoute,
          builder: (_, _) {
            pushedRoutes.add(AppRouter.premiumRoute);
            return const Scaffold(body: Text('Premium Screen'));
          },
        ),
      ],
    );

    return MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Directionality(
        textDirection: direction,
        child: MaterialApp.router(
          theme: theme ?? AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
  }

  testWidgets(
    'never spoils target audio before solving, plays true 0.3x speed after solve, supports Translate/Voice/English, and opens Full Deck',
    (tester) async {
      await tester.pumpWidget(
        wrap(user: const UserEntity(id: 'u_pw', email: 'pw@vowl.app', isPremium: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('DAILY WORD'), findsOneWidget);
      expect(find.text('Core'), findsNothing);
      expect(find.text('· Core'), findsNothing);
      expect(find.text('0/3'), findsOneWidget);
      expect(find.text('Full Deck ›'), findsOneWidget);
      // Before solving, 1 compact [🔊 | 🌐 Translate] pill speaks definition only (NEVER secret answer) and keeps Hear Clue text hidden.
      expect(find.bySemanticsLabel('Hear Clue'), findsOneWidget);
      expect(find.text('Hear Clue'), findsNothing);
      expect(find.text('Listen'), findsNothing);
      expect(find.text('0.3×'), findsNothing);
      expect(find.text('ADJECTIVE'), findsOneWidget);
      expect(find.text(word1.definition), findsOneWidget);
      expect(find.text('articulate'), findsOneWidget);
      expect(
        find.text('She was remarkably _____ during the panel.', findRichText: true),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('Hear Clue'));
      verify(() => mockTts.speak(word1.definition)).called(1);
      verifyNever(() => mockTts.speak('articulate'));

      // Translate clue -> single [🔊 | 🌐 EN] pill speaks translated clue and switches cleanly back.
      await tester.tap(find.text('Translate'));
      await tester.pumpAndSettle();
      expect(find.text('[HI] ${word1.definition}'), findsOneWidget);
      expect(find.text('EN'), findsOneWidget);
      expect(find.bySemanticsLabel('Voice'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Hear Clue'));
      verify(() => mockTts.speak('[HI] ${word1.definition}', locale: 'hi-IN')).called(1);
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      expect(find.text(word1.definition), findsOneWidget);

      // Tap distractor first -> soft wrong, not mastered on first try.
      await tester.tap(find.text('concise'));
      await tester.pumpAndSettle();
      verify(() => mockSound.playSoftWrong()).called(1);
      expect(tester.widget<Text>(find.text('concise')).style?.color, AppColors.rose700);

      // Tap correct option inside choice bar -> unlocks word + marks learned + reveals Listen & true 0.3x speed.
      await tester.tap(find.text('articulate').last);
      await tester.pumpAndSettle();

      verify(() => mockService.markWordLearned(word1, mastered: false)).called(1);
      expect(find.text('1/3'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(find.text('Saved to Word Bank'), findsOneWidget);
      expect(find.text('Next Word ›'), findsOneWidget);
      expect(find.textContaining('/ɑːrˈtɪk.jə.lət/'), findsOneWidget);

      // Solved layout: 1-line headline + subtitle below + Listen/0.3x/Translate in 1 aligned row.
      final wordRect = tester.getRect(find.text('articulate').first);
      final subtitleRect = tester.getRect(find.text('/ɑːrˈtɪk.jə.lət/ · (adjective)'));
      expect(wordRect.height, lessThan(28.0));
      expect(subtitleRect.top, greaterThan(wordRect.top));
      expect(subtitleRect.height, lessThan(22.0));
      final listenRect = tester.getRect(find.text('Listen'));
      final slowRect = tester.getRect(find.text('0.3×'));
      final translateRect = tester.getRect(find.text('Translate'));
      expect(listenRect.top, greaterThan(subtitleRect.bottom));
      expect((listenRect.center.dy - slowRect.center.dy).abs(), lessThan(2.0));
      expect((listenRect.center.dy - translateRect.center.dy).abs(), lessThan(2.0));
      expect(listenRect.right, lessThan(slowRect.left));
      expect(slowRect.right, lessThan(translateRect.left));

      await tester.tap(find.text('Translate'));
      await tester.pumpAndSettle();
      final enRect = tester.getRect(find.text('EN'));
      expect((tester.getRect(find.text('Listen')).center.dy - enRect.center.dy).abs(), lessThan(2.0));
      // Solved cloze blank must fill with the translated word (never English word.word) when translated.
      expect(
        find.text('[HI] She was remarkably [HI] articulate during the panel.', findRichText: true),
        findsOneWidget,
      );
      await tester.tap(find.text('Listen'));
      verify(() => mockTts.speak('[HI] articulate', locale: 'hi-IN')).called(1);
      await tester.tap(find.text('0.3×'));
      verify(() => mockTts.speak('[HI] articulate', rate: 0.3, locale: 'hi-IN')).called(1);
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      expect(
        find.text('She was remarkably articulate during the panel.', findRichText: true),
        findsOneWidget,
      );

      await tester.tap(find.text('Listen'));
      verify(() => mockTts.speak('articulate')).called(1);
      await tester.tap(find.text('0.3×'));
      verify(() => mockTts.speak('articulate', rate: 0.3)).called(1);
      verifyNever(() => mockTts.speakComparison(any()));

      await tester.tap(find.text('Next Word ›'));
      await tester.pumpAndSettle();
      expect(find.text('Write a _____ project update.', findRichText: true), findsOneWidget);
      expect(find.text(word2.definition), findsOneWidget);

      // Solve word2 on first try -> mastered: true.
      await tester.tap(find.text('concise').last);
      await tester.pumpAndSettle();
      verify(() => mockService.markWordLearned(word2, mastered: true)).called(1);
      expect(find.text('2/3'), findsOneWidget);

      // Next Word -> word3 (final word in set) -> calls completeDailySession()!
      await tester.tap(find.text('Next Word ›'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('resilient').last);
      await tester.pumpAndSettle();
      verify(() => mockService.markWordLearned(word3, mastered: true)).called(1);
      verify(() => mockService.completeDailySession()).called(1);
      expect(find.text('3/3'), findsOneWidget);
      expect(find.text('+5 XP'), findsOneWidget);
      expect(find.text('+10'), findsOneWidget);
      expect(find.text('Practice Deck ›'), findsOneWidget);
      // Tapping unlocked word opens full Daily Words experience.
      await tester.tap(find.text('resilient'));
      await tester.pumpAndSettle();
      expect(pushedRoutes, contains(AppRouter.dailyWordsRoute));
    },
  );

  testWidgets('falls back to reveal pill when < 3 words exist in set', (
    tester,
  ) async {
    const smallSet = DailyWordSet(day: 2, theme: 'Focus', words: [word1, word2]);
    when(() => mockService.todaysWords).thenReturn(smallSet);
    when(
      () => mockService.loadTodaysWords(isPremium: any(named: 'isPremium')),
    ).thenAnswer((_) async => smallSet);

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Tap to show meaning'), findsOneWidget);
    await tester.tap(find.text('Tap to show meaning'));
    await tester.pumpAndSettle();
    expect(find.text(word1.definition), findsOneWidget);
  });

  testWidgets(
    'renders null fallback, completed state, and Leitner rescue review bar navigation',
    (tester) async {
      when(() => mockService.todaysWords).thenReturn(null);
      when(
        () => mockService.loadTodaysWords(isPremium: any(named: 'isPremium')),
      ).thenAnswer((_) async => null);
      when(() => mockService.wordsForReview).thenReturn(const [
        WordProgress(wordId: 'r1', word: 'one', learnedDate: '2026-12-18'),
        WordProgress(wordId: 'r2', word: 'two', learnedDate: '2026-12-18'),
        WordProgress(wordId: 'r3', word: 'three', learnedDate: '2026-12-18'),
      ]);

      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      expect(find.text('Daily 10 Words Ready'), findsOneWidget);
      expect(find.text('Open Words ›'), findsOneWidget);
      expect(find.text('3 words due for review — Practice ›'), findsOneWidget);

      await tester.tap(find.text('3 words due for review — Practice ›'));
      await tester.pumpAndSettle();
      expect(pushedRoutes, contains('${AppRouter.wordBankRoute}?filter=practice'));

      when(() => mockService.isInitialized).thenReturn(true);
    when(() => mockService.activeUserId).thenReturn('u_pw');
    when(() => mockService.currentDay).thenReturn(1);
    when(() => mockService.completedDay).thenReturn(0);
    when(
      () => mockService.init(
        userId: any(named: 'userId'),
        skillTier: any(named: 'skillTier'),
        totalLevelsCompleted: any(named: 'totalLevelsCompleted'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockService.completeDailySession()).thenAnswer((_) async {});
    when(() => mockService.todaysWords).thenReturn(threeWordSet);
      when(() => mockService.isTodayCompleted).thenReturn(true);
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      expect(find.text("Today's words mastered"), findsOneWidget);
      expect(find.text('Session Bonus'), findsOneWidget);
      expect(find.text('+5 XP'), findsOneWidget);
      expect(find.text('+10'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(3));
      expect(find.text('Practice Deck ›'), findsOneWidget);
    },
  );

  testWidgets(
    'resumes uncompleted multi-day set on next unlearned word without repeating earlier days',
    (tester) async {
      when(() => mockService.isWordLearned('w1')).thenReturn(true);

      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      expect(find.text('concise'), findsOneWidget);
      expect(find.text(word2.definition), findsOneWidget);
      expect(find.text('Write a _____ project update.', findRichText: true), findsOneWidget);
      expect(find.text('1/3'), findsOneWidget);

      // Tapping the header pill opens the full Daily Words deck.
      await tester.tap(find.text('Full Deck ›'));
      await tester.pumpAndSettle();
      expect(pushedRoutes, contains(AppRouter.dailyWordsRoute));
    },
  );

  testWidgets(
    'enforces 5-word free ad gate on 10-word sets and unlocks Words 6-7 via Rewarded Ad or Premium bypass',
    (tester) async {
      final tenWords = List<DailyWord>.generate(
        10,
        (i) => DailyWord(
          id: 'ten_${i + 1}',
          word: 'term${i + 1}',
          phonetic: '/t${i + 1}/',
          partOfSpeech: 'noun',
          definition: 'Meaning of term ${i + 1}.',
          example: 'Use term${i + 1} in context.',
          difficulty: 2,
          frequencyRank: 100 + i,
        ),
      );
      final tenWordSet = DailyWordSet(day: 1, theme: 'Saying Hello', words: tenWords);
      var unlockedLimit = 5;
      when(() => mockService.todaysWords).thenReturn(tenWordSet);
      when(() => mockService.loadTodaysWords(isPremium: any(named: 'isPremium')))
          .thenAnswer((_) async => tenWordSet);
      when(() => mockService.unlockedWordLimitToday).thenAnswer((_) => unlockedLimit);
      when(() => mockService.unlockNextAdTierToday()).thenAnswer((_) async {
        unlockedLimit = 7;
        return 7;
      });
      // First 4 free words done -> active on Word 5 (term5). Solving it locks Word 6 behind Gate 1.
      when(() => mockService.isWordLearned(any())).thenAnswer((inv) {
        final id = inv.positionalArguments.first as String;
        final idx = int.tryParse(id.replaceFirst('ten_', '')) ?? 99;
        return idx <= 4;
      });
      when(
        () => mockAdService.showRewardedAd(
          context: any(named: 'context'),
          isPremium: any(named: 'isPremium'),
          onUserEarnedReward: any(named: 'onUserEarnedReward'),
          onDismissed: any(named: 'onDismissed'),
        ),
      ).thenAnswer((inv) async {
        final onEarned =
            inv.namedArguments[#onUserEarnedReward] as void Function(RewardItem);
        final onDismiss = inv.namedArguments[#onDismissed] as VoidCallback;
        onEarned(RewardItem(1, 'unlock'));
        onDismiss();
      });

      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      // Quiz distractors on 10-word sets must avoid already-solved words so learners cannot solve by elimination.
      final optsW1 = HomePowerWordLogic.buildQuizOptions(tenWords[0], tenWordSet);
      final optsW4 = HomePowerWordLogic.buildQuizOptions(
        tenWords[3],
        tenWordSet,
        solvedIds: {'ten_1', 'ten_2', 'ten_3'},
      );
      expect(optsW4.any((w) => w == 'term1' || w == 'term2' || w == 'term3'), isFalse);
      expect(optsW1.toSet().length, 3);

      // Header must not clutter with "Saying Hello"; Word 5 solves cleanly -> Unlock 6–7 › (NOT Next Word ›).
      expect(find.text('Saying Hello'), findsNothing);
      expect(find.text('4/10'), findsOneWidget);
      await tester.tap(find.text('term5'));
      await tester.pumpAndSettle();

      expect(find.text('5/10'), findsOneWidget);
      expect(find.text('Next Word ›'), findsNothing);
      expect(find.text('Unlock 6–7 ›'), findsOneWidget);

      await tester.tap(find.text('Unlock 6–7 ›'));
      await tester.pumpAndSettle();

      final gateTitleFinder = find.text('5/10 Done · Unlock 6–7');
      final watchBtnTextFinder = find.text('Watch Ad');
      final proBtnTextFinder = find.text('Go Premium');
      expect(gateTitleFinder, findsOneWidget);
      expect(watchBtnTextFinder, findsOneWidget);
      expect(proBtnTextFinder, findsOneWidget);
      expect(find.text('term6'), findsNothing);

      // Title and both paired CTA button labels must fit strictly on 1 line with equal height.
      expect(tester.getRect(gateTitleFinder).height, lessThan(24.0));
      expect(tester.getRect(watchBtnTextFinder).height, lessThan(20.0));
      expect(tester.getRect(proBtnTextFinder).height, lessThan(20.0));
      final watchBtnBox = find.ancestor(of: watchBtnTextFinder, matching: find.byType(Material)).first;
      final proBtnBox = find.ancestor(of: proBtnTextFinder, matching: find.byType(Material)).first;
      expect((tester.getRect(watchBtnBox).height - tester.getRect(proBtnBox).height).abs(), lessThan(0.5));
      expect(tester.getRect(watchBtnBox).top, tester.getRect(proBtnBox).top);

      await tester.tap(watchBtnTextFinder);
      await tester.pumpAndSettle();

      verify(() => mockService.unlockNextAdTierToday()).called(1);
      expect(find.text('5/10 Done · Unlock 6–7'), findsNothing);
      // Must unlock strictly Word 6 first (never skip Words 6-7), then Word 7, then Gate 2.
      expect(find.text('term6'), findsOneWidget);
      await tester.tap(find.text('term6').last);
      await tester.pumpAndSettle();
      expect(find.text('Next Word ›'), findsOneWidget);
      await tester.tap(find.text('Next Word ›'));
      await tester.pumpAndSettle();
      expect(find.text('term7'), findsOneWidget);
      await tester.tap(find.text('term7').last);
      await tester.pumpAndSettle();
      expect(find.text('Unlock 8–9 ›'), findsOneWidget);
      await tester.tap(find.text('Unlock 8–9 ›'));
      await tester.pumpAndSettle();
      expect(find.text('7/10 Done · Unlock 8–9'), findsOneWidget);

      // Re-stub 5/10 learned and reset to Gate 1 to test Go Premium + Premium bypass.
      when(() => mockService.isWordLearned(any())).thenAnswer((inv) {
        final id = inv.positionalArguments.first as String;
        final idx = int.tryParse(id.replaceFirst('ten_', '')) ?? 99;
        return idx <= 5;
      });
      unlockedLimit = 5;
      await tester.pumpWidget(
        wrap(user: const UserEntity(id: 'u_pw2', email: 'pw2@vowl.app')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Go Premium'));
      await tester.pumpAndSettle();
      expect(pushedRoutes, contains(AppRouter.premiumRoute));

      await tester.pumpWidget(
        wrap(user: const UserEntity(id: 'u_pro', email: 'pro@vowl.app', isPremium: true)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Watch Ad'), findsNothing);
      expect(find.text('term6'), findsOneWidget);
    },
  );

  testWidgets('uses crisp white text on dark red wrong choice pill in Dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(theme: AppTheme.darkTheme));
    await tester.pumpAndSettle();

    await tester.tap(find.text('concise'));
    await tester.pumpAndSettle();

    expect(tester.widget<Text>(find.text('concise')).style?.color, Colors.white);
  });

  testWidgets(
    'passes 320x568 2.0x RTL Dark layout invariants without ellipsis or overflow',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          theme: AppTheme.darkTheme,
          size: const Size(320, 568),
          textScale: 2.0,
          direction: TextDirection.rtl,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(BackdropFilter), findsNothing);
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(text.overflow, isNot(TextOverflow.ellipsis));
      }
      for (final box in tester.widgetList<FittedBox>(find.byType(FittedBox))) {
        expect(
          find.descendant(
            of: find.byWidget(box),
            matching: find.byType(Text),
          ),
          findsNothing,
        );
      }
    },
  );

  testWidgets(
    'free user translates after watching rewarded ad, plays translated TTS, and toggles cleanly back to English',
    (tester) async {
      when(
        () => mockAdService.showRewardedAd(
          context: any(named: 'context'),
          isPremium: any(named: 'isPremium'),
          onUserEarnedReward: any(named: 'onUserEarnedReward'),
          onDismissed: any(named: 'onDismissed'),
        ),
      ).thenAnswer((inv) async {
        // Real AdMob ad.show() returns immediately while user watches the ad;
        // callbacks fire asynchronously later when the reward completes.
        final onEarned =
            inv.namedArguments[#onUserEarnedReward] as void Function(RewardItem);
        final onDismiss = inv.namedArguments[#onDismissed] as VoidCallback;
        Future<void>.delayed(const Duration(milliseconds: 40), () {
          onEarned(RewardItem(1, 'translate'));
          onDismiss();
        });
      });

      await tester.pumpWidget(
        wrap(user: const UserEntity(id: 'u_free_tr', email: 'free@vowl.app', isPremium: false)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Translate'));
      await tester.pumpAndSettle();
      expect(find.text('Watch Ad (1 Translation)'), findsOneWidget);

      await tester.tap(find.text('Watch Ad (1 Translation)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpAndSettle();

      expect(find.text('[HI] ${word1.definition}'), findsOneWidget);
      expect(find.text('EN'), findsOneWidget);
      expect(find.bySemanticsLabel('Voice'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Hear Clue'));
      verify(() => mockTts.speak('[HI] ${word1.definition}', locale: 'hi-IN')).called(1);

      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      expect(find.text(word1.definition), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Hear Clue'));
      verify(() => mockTts.speak(word1.definition)).called(1);
    },
  );
}
