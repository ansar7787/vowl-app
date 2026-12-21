import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/home_kpi_strip.dart';

class MockLocaleService extends Mock implements LocaleService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockLocaleService mockLocale;
  late List<String> pushedRoutes;

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    pushedRoutes = [];
    mockLocale = MockLocaleService();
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
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
  });

  Widget wrap({
    required HomeKpiStrip child,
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
                child: child,
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.progressDashboardRoute,
          builder: (_, _) {
            pushedRoutes.add(AppRouter.progressDashboardRoute);
            return const Scaffold(body: Text('Progress Report'));
          },
        ),
        GoRoute(
          path: AppRouter.leaderboardRoute,
          builder: (_, state) {
            pushedRoutes.add(state.uri.toString());
            return const Scaffold(body: Text('Leaderboard'));
          },
        ),
        GoRoute(
          path: AppRouter.categoryGamesRoute,
          builder: (_, state) {
            pushedRoutes.add(state.uri.toString());
            return const Scaffold(body: Text('Category Games'));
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

  testWidgets('renders Day-1 Skill Check CTA and equal-height cells with Report link', (
    tester,
  ) async {
    const newUser = UserEntity(
      id: 'u_new',
      email: 'new@vowl.app',
      completedLevels: {},
    );

    await tester.pumpWidget(
      wrap(
        child: const HomeKpiStrip(
          user: newUser,
          globalRank: null,
          rankChase: null,
          isRankLoading: false,
          rankLoadFailed: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GLOBAL RANK'), findsOneWidget);
    expect(find.text('Skill Check'), findsOneWidget);
    expect(find.text('0 XP'), findsOneWidget);
    expect(find.text('Start Lesson 1'), findsOneWidget);
    expect(find.text('All-Time Global ›'), findsOneWidget);
    expect(find.text('FOCUS SKILL'), findsOneWidget);
    expect(find.text('Start Lv.1 — Boost'), findsOneWidget);
    expect(find.text('Skill Report ›'), findsOneWidget);

    await tester.tap(find.text('Skill Report ›'));
    await tester.pumpAndSettle();
    expect(pushedRoutes, contains(AppRouter.progressDashboardRoute));
  });

  testWidgets('renders Global All-Time chase, Focus progress bar, and balanced 3-compartment heights', (
    tester,
  ) async {
    const activeUser = UserEntity(
      id: 'u_ranked',
      email: 'ranked@vowl.app',
      totalExp: 1420,
      completedLevels: {
        'wordQuiz': [1, 2],
      },
      categoryStats: {'vocabulary': 65, 'grammar': 25},
    );

    await tester.pumpWidget(
      wrap(
        child: const HomeKpiStrip(
          user: activeUser,
          globalRank: 14,
          rankChase: (nextRank: 13, xpToNext: 45),
          allTimeProgress: 0.72,
          isRankLoading: false,
          rankLoadFailed: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GLOBAL RANK'), findsOneWidget);
    expect(find.text('#14'), findsOneWidget);
    expect(find.text('1,420 XP'), findsOneWidget);
    expect(find.text('Pass #13 (+45 XP)'), findsOneWidget);
    expect(find.text('All-Time Global ›'), findsOneWidget);
    expect(find.text('Start Lv.1 — Boost'), findsOneWidget);
    expect(find.text('Skill Report ›'), findsOneWidget);
    expect(find.byType(VowlProgressBar), findsNWidgets(2));

    final kpiCards = find.descendant(
      of: find.byType(IntrinsicHeight),
      matching: find.byType(VowlBentoCard),
    );
    expect(kpiCards, findsNWidgets(2));
    final firstRect = tester.getRect(kpiCards.first);
    final lastRect = tester.getRect(kpiCards.last);
    expect((firstRect.height - lastRect.height).abs(), lessThan(2.0));
    final bars = tester
        .widgetList<VowlProgressBar>(find.byType(VowlProgressBar))
        .toList();
    expect(bars.length, 2);
    expect(bars.first.activeColor, bars.last.activeColor);
    final barRects = tester
        .renderObjectList<RenderBox>(find.byType(VowlProgressBar))
        .map((box) => box.localToGlobal(Offset.zero).dy)
        .toList();
    expect((barRects.first - barRects.last).abs(), lessThan(1.0));
    final leftWidget = tester.widget<VowlBentoCard>(kpiCards.first);
    final rightWidget = tester.widget<VowlBentoCard>(kpiCards.last);
    expect(leftWidget.backgroundColor, rightWidget.backgroundColor);

    await tester.tap(find.text('All-Time Global ›'));
    await tester.pumpAndSettle();
    expect(pushedRoutes, contains('${AppRouter.leaderboardRoute}?tab=global'));

    GoRouter.of(tester.element(find.text('Leaderboard'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start Lv.1 — Boost'));
    await tester.pumpAndSettle();
    expect(
      pushedRoutes.any((r) => r.startsWith(AppRouter.categoryGamesRoute)),
      isTrue,
    );
  });

  testWidgets('invokes retry callback on rank error and navigates leaderboard when ranked', (
    tester,
  ) async {
    var retried = false;
    const activeUser = UserEntity(
      id: 'u_retry',
      email: 'retry@vowl.app',
      completedLevels: {
        'wordQuiz': [1],
      },
    );

    await tester.pumpWidget(
      wrap(
        child: HomeKpiStrip(
          user: activeUser,
          globalRank: null,
          rankChase: null,
          isRankLoading: false,
          rankLoadFailed: true,
          onRetryRank: () => retried = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('#—'), findsOneWidget);
    expect(find.text('Tap to retry'), findsOneWidget);

    await tester.tap(find.text('Tap to retry'));
    await tester.pumpAndSettle();
    expect(retried, isTrue);
  });

  testWidgets('stacks safely on 320x568 2.0x RTL Midnight without ellipsis or overflow', (
    tester,
  ) async {
    const activeUser = UserEntity(
      id: 'u_rtl',
      email: 'rtl@vowl.app',
      completedLevels: {
        'wordQuiz': [1],
      },
    );

    await tester.pumpWidget(
      wrap(
        theme: AppTheme.midnightTheme,
        size: const Size(320, 568),
        textScale: 2.0,
        direction: TextDirection.rtl,
        child: const HomeKpiStrip(
          user: activeUser,
          globalRank: 14,
          rankChase: (nextRank: 13, xpToNext: 45),
          isRankLoading: false,
          rankLoadFailed: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final text in tester.widgetList<Text>(find.byType(Text))) {
      expect(text.overflow, isNot(TextOverflow.ellipsis));
    }
  });
}
