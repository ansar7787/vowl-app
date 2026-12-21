import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/word_progress.dart';
import 'package:vowl/features/home/presentation/widgets/home_quick_practice_cards.dart';
import 'package:vowl/features/home/presentation/widgets/home_quick_practice_strip.dart';
import 'package:vowl/features/home/presentation/widgets/home_skill_practice_selector.dart';

class MockLocaleService extends Mock implements LocaleService {}

class MockDailyWordsService extends Mock implements DailyWordsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockLocaleService mockLocale;
  late MockDailyWordsService mockDailyWords;
  late List<String> navigatedRoutes;

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    navigatedRoutes = [];
    mockLocale = MockLocaleService();
    mockDailyWords = MockDailyWordsService();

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

    when(() => mockDailyWords.wordBankSize).thenReturn(0);
    when(() => mockDailyWords.wordsForReview).thenReturn(const []);
    if (di.sl.isRegistered<DailyWordsService>()) {
      di.sl.unregister<DailyWordsService>();
    }
    di.sl.registerSingleton<DailyWordsService>(mockDailyWords);
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<DailyWordsService>()) {
      di.sl.unregister<DailyWordsService>();
    }
  });

  Widget wrap({
    required UserEntity user,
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
            body: SingleChildScrollView(
              child: HomeQuickPracticeStrip(user: user),
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.allGamesRoute,
          builder: (_, _) {
            navigatedRoutes.add(AppRouter.allGamesRoute);
            return const Scaffold(body: Text('All Games Hub'));
          },
        ),
        GoRoute(
          path: AppRouter.arenaRoute,
          builder: (_, _) {
            navigatedRoutes.add(AppRouter.arenaRoute);
            return const Scaffold(body: Text('Arena'));
          },
        ),
        GoRoute(
          path: AppRouter.arenaHistoryRoute,
          builder: (_, _) {
            navigatedRoutes.add(AppRouter.arenaHistoryRoute);
            return const Scaffold(body: Text('Arena History'));
          },
        ),
        GoRoute(
          path: AppRouter.masteryDuelRoute,
          builder: (_, state) {
            navigatedRoutes.add(state.uri.toString());
            return Scaffold(appBar: AppBar(), body: const Text('Mastery Duel'));
          },
        ),
        GoRoute(
          path: AppRouter.wordBankRoute,
          builder: (_, state) {
            navigatedRoutes.add(state.uri.toString());
            return const Scaffold(body: Text('Word Bank Route'));
          },
        ),
        GoRoute(
          path: AppRouter.levelsRoute,
          builder: (_, state) {
            navigatedRoutes.add(state.uri.toString());
            return const Scaffold(body: Text('Levels Map'));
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
    'renders equal-height Arena (Players/AI + Buddy vs Revo) and live Word Bank above Skill Practice, routes All 100 via pushed /all-games',
    (tester) async {
      when(() => mockDailyWords.wordBankSize).thenReturn(12);
      when(() => mockDailyWords.wordsForReview).thenReturn(const [
        WordProgress(wordId: 'r1', word: 'one', learnedDate: '2026-12-19'),
        WordProgress(wordId: 'r2', word: 'two', learnedDate: '2026-12-19'),
      ]);

      final user = UserEntity(
        id: 'u_qp',
        email: 'qp@vowl.app',
        skillTier: 'intermediate',
        recentActivities: [
          {'type': 'quest', 'gameType': GameSubtype.readAndAnswer.name, 'level': 1},
        ],
        completedLevels: {
          GameSubtype.flashcards.name: const [1],
          GameSubtype.writingEmail.name: const [1, 2, 3, 4],
        },
        starRatings: {
          GameSubtype.writingEmail.name: const {'1': 3, '2': 3, '3': 3, '4': 3},
        },
      );

      await tester.pumpWidget(wrap(user: user));
      await tester.pumpAndSettle();

      // Consistent 1:1 HomeBentoToolCard pair sits strictly above Skill Practice.
      final toolCards = find.byType(HomeBentoToolCard);
      expect(toolCards, findsNWidgets(2));
      final leftRect = tester.getRect(toolCards.first);
      final rightRect = tester.getRect(toolCards.last);
      expect((leftRect.height - rightRect.height).abs(), lessThan(2.0));

      // 1v1 Avatar and Emerald Bolt containers match exact 28x28 size, r=8 curve, and border color.
      final boltBoxFinder = find.ancestor(
        of: find.byIcon(Icons.bolt_rounded),
        matching: find.byType(Container),
      ).first;
      final avatarBoxFinder = find.ancestor(
        of: find.byIcon(Icons.person_rounded),
        matching: find.byType(Container),
      ).at(1);
      expect(tester.getSize(boltBoxFinder), const Size(28, 28));
      expect(tester.getSize(avatarBoxFinder), const Size(28, 28));
      final tokensLight = tester.element(boltBoxFinder).tokens;
      final boltFg = tester.widget<Container>(boltBoxFinder).foregroundDecoration as BoxDecoration;
      final avatarFg = tester.widget<Container>(avatarBoxFinder).foregroundDecoration as BoxDecoration;
      expect(boltFg.border, Border.all(color: tokensLight.border, width: 1.0));
      expect(avatarFg.border, Border.all(color: tokensLight.border, width: 1.0));
      expect(boltFg.border, equals(avatarFg.border));

      expect(find.text('PvP · AI'), findsOneWidget);
      expect(find.text('Players or AI match'), findsOneWidget);
      expect(find.text('VS'), findsOneWidget);
      expect(find.text('Offline'), findsNothing);
      expect(find.text('Ollie'), findsOneWidget);
      expect(find.text('vs'), findsOneWidget);
      expect(find.text('Revo ›'), findsOneWidget);
      expect(find.text('12 saved'), findsOneWidget);
      expect(find.text('2 due for review'), findsOneWidget);
      expect(find.text('Start Review ›'), findsOneWidget);
      expect(find.text('New · ~2 min ›'), findsNothing);
      expect(find.text('Lv.5 · 1 to ★ ›'), findsOneWidget);

      expect(
        tester.getTopLeft(find.text('1v1 Word Duel')).dy,
        lessThan(tester.getTopLeft(find.text('Skill Practice')).dy),
      );

      // <Buddy> vs Revo resolves custom buddy name & unlocked category dynamically; Start Review goes to practice.
      await tester.tap(find.text('Revo ›'));
      await tester.pumpAndSettle();
      expect(
        navigatedRoutes,
        contains('${AppRouter.masteryDuelRoute}?categoryId=vocabulary'),
      );

      await tester.pumpWidget(wrap(user: user));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start Review ›'));
      await tester.pumpAndSettle();
      expect(navigatedRoutes, contains('${AppRouter.wordBankRoute}?filter=practice'));

      await tester.pumpWidget(wrap(user: user));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lv.5 · 1 to ★ ›'));
      await tester.pumpAndSettle();
      expect(
        navigatedRoutes,
        contains('${AppRouter.levelsRoute}?category=writing&gameType=writingEmail'),
      );

      // All 100 pushes /all-games so Back returns directly to Home instead of closing app.
      await tester.pumpWidget(wrap(user: user));
      await tester.pumpAndSettle();
      expect(find.text('All 100 ›'), findsOneWidget);
      expect(find.byIcon(LucideIcons.gamepad2), findsOneWidget);
      await tester.tap(find.text('All 100 ›'));
      await tester.pumpAndSettle();
      expect(navigatedRoutes, contains(AppRouter.allGamesRoute));
    },
  );

  testWidgets('shuffles across unlocked MasteryDuel categories on consecutive <Buddy> vs Revo taps without back-to-back repeats', (
    tester,
  ) async {
    const multiCatUser = UserEntity(
      id: 'u_multi',
      email: 'multi@vowl.app',
      completedLevels: {
        'flashcards': [1],
        'storyBuilder': [1],
      },
    );
    await tester.pumpWidget(wrap(user: multiCatUser));
    await tester.pumpAndSettle();

    final seen = <String>[];
    for (int i = 0; i < 4; i++) {
      navigatedRoutes.clear();
      await tester.tap(find.text('Revo ›'));
      await tester.pumpAndSettle();
      final route = navigatedRoutes.last;
      expect(route, startsWith('${AppRouter.masteryDuelRoute}?categoryId='));
      seen.add(Uri.parse(route).queryParameters['categoryId']!);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
    // Never repeats the exact same category back-to-back and visits both vocabulary & elitemastery.
    expect(seen.toSet(), containsAll(['vocabulary', 'elitemastery']));
    for (int i = 1; i < seen.length; i++) {
      expect(seen[i], isNot(seen[i - 1]));
    }
  });

  testWidgets(
    'personalizes Skill Practice recommendations differently for beginner vs advanced learners and falls back to Match History / Today Words when empty',
    (tester) async {
      const beginner = UserEntity(
        id: 'u_beg',
        email: 'beg@vowl.app',
        skillTier: 'beginner',
      );
      await tester.pumpWidget(wrap(user: beginner));
      await tester.pumpAndSettle();
      expect(find.text('0 saved'), findsOneWidget);
      expect(find.text('No saved words yet'), findsOneWidget);
      expect(find.text("Today's Words ›"), findsOneWidget);
      expect(find.text('Match History ›'), findsOneWidget);
      expect(find.text('Elevator Pitch'), findsNothing);

      const advanced = UserEntity(
        id: 'u_adv',
        email: 'adv@vowl.app',
        skillTier: 'advanced',
        vowlMascot: 'vowl_prime',
        buddyNicknames: {'vowl_prime': 'SparkyChampion'},
        completedLevels: {'flashcards': [1]},
        duelWins: 7,
        duelLosses: 3,
      );
      await tester.pumpWidget(wrap(user: advanced));
      await tester.pumpAndSettle();
      // Shows real persisted duel win-rate + match count when user has prior duels.
      expect(find.text('70% win · 10 duels'), findsOneWidget);
      // Caps buddy name strictly at <= 9 characters without ellipsis and keeps it on 1 line.
      expect(find.text('SparkyCha'), findsOneWidget);
      expect(tester.getRect(find.text('SparkyCha')).height, lessThan(20.0));
      final day1 = HomeSkillPracticeSelector.select(
        tester.element(find.byType(HomeQuickPracticeStrip)),
        advanced,
        nowOverride: DateTime(2026, 12, 20),
      ).map((e) => e.subtype).toList();
      final day2 = HomeSkillPracticeSelector.select(
        tester.element(find.byType(HomeQuickPracticeStrip)),
        advanced,
        nowOverride: DateTime(2026, 12, 21),
      ).map((e) => e.subtype).toList();
      expect(day1.length, 4);
      expect(day2.length, 4);
      expect(day1, isNot(equals(day2)));

      // Renders 2-col side-by-side Duel|WordBank row + 2x2 Skill Practice grid on 360x800 (no vertical stacking).
      await tester.pumpWidget(wrap(user: advanced, size: const Size(360, 800)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final toolCards360 = find.byType(HomeBentoToolCard);
      final duelRect = tester.getRect(toolCards360.first);
      final bankRect = tester.getRect(toolCards360.last);
      expect(duelRect.top, bankRect.top);
      expect(duelRect.left, lessThan(bankRect.left));
      expect((duelRect.height - bankRect.height).abs(), lessThan(2.0));
      final skillTiles = find.byType(HomeQuickBentoTile);
      expect(skillTiles, findsNWidgets(4));
      expect(tester.getRect(skillTiles.at(0)).top, tester.getRect(skillTiles.at(1)).top);
      expect(tester.getRect(skillTiles.at(2)).top, tester.getRect(skillTiles.at(3)).top);
      expect(tester.getRect(find.text('SparkyCha')).height, lessThan(20.0));
    },
  );

  testWidgets(
    'passes 320x568 2.0x RTL Dark and 800x1280 layout invariants without ellipsis or overflow',
    (tester) async {
      const user = UserEntity(id: 'u_qp_rtl', email: 'rtl@vowl.app');
      for (final spec in [
        (size: const Size(320, 568), scale: 2.0, dir: TextDirection.rtl),
        (size: const Size(800, 1280), scale: 1.5, dir: TextDirection.ltr),
      ]) {
        await tester.pumpWidget(
          wrap(
            user: user,
            theme: AppTheme.darkTheme,
            size: spec.size,
            textScale: spec.scale,
            direction: spec.dir,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final text in tester.widgetList<Text>(find.byType(Text))) {
          expect(text.overflow, isNot(TextOverflow.ellipsis));
        }
      }
    },
  );

  testWidgets('hides stale DailyWords counts when service activeUserId belongs to a different account', (
    tester,
  ) async {
    when(() => mockDailyWords.activeUserId).thenReturn('u_account_a');
    when(() => mockDailyWords.wordBankSize).thenReturn(24);
    when(() => mockDailyWords.wordsForReview).thenReturn(const [
      WordProgress(wordId: 'r1', word: 'one', learnedDate: '2026-12-19'),
    ]);

    const accountB = UserEntity(id: 'u_account_b', email: 'b@vowl.app');
    await tester.pumpWidget(wrap(user: accountB));
    await tester.pumpAndSettle();

    expect(find.text('24 saved'), findsNothing);
    expect(find.text('1 due for review'), findsNothing);
    expect(find.text('0 saved'), findsOneWidget);
    expect(find.text('No saved words yet'), findsOneWidget);
  });
}
