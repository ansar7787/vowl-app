import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/home_hero_lesson_card.dart';

class MockHapticService extends Mock implements HapticService {}

class MockSoundService extends Mock implements SoundService {}

class MockLocaleService extends Mock implements LocaleService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockHapticService mockHaptic;
  late MockSoundService mockSound;
  late MockLocaleService mockLocale;
  late List<String> pushedRoutes;

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    pushedRoutes = [];
    mockHaptic = MockHapticService();
    mockSound = MockSoundService();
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

    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockSound.playMascotInteraction()).thenAnswer((_) async {});

    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<SoundService>()) di.sl.unregister<SoundService>();
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<SoundService>()) di.sl.unregister<SoundService>();
  });

  Widget wrap({
    required Widget child,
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
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: child,
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.vowlMascotRoute,
          builder: (_, _) {
            pushedRoutes.add(AppRouter.vowlMascotRoute);
            return const Scaffold(body: Text('Buddy Nest'));
          },
        ),
        GoRoute(
          path: AppRouter.levelsRoute,
          builder: (_, state) {
            pushedRoutes.add(state.uri.toString());
            return const Scaffold(body: Text('Level Map'));
          },
        ),
        GoRoute(
          path: AppRouter.streakRoute,
          builder: (_, _) {
            pushedRoutes.add(AppRouter.streakRoute);
            return const Scaffold(body: Text('Streak Route'));
          },
        ),
      ],
    );

    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, _) => MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Directionality(
          textDirection: direction,
          child: MaterialApp.router(
            key: UniqueKey(),
            theme: theme ?? AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      ),
    );
  }

  testWidgets('HomeHeroLessonCard.shimmer renders HomeHeroLessonSkeleton', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(child: const HomeHeroLessonCard.shimmer()));
    expect(find.byType(HomeHeroLessonSkeleton), findsOneWidget);
  });

  testWidgets(
    'renders Clean Swiss Bento 4-compartment stage, real telemetry (zero mock ~2 min), 50/50 Buddy|Streak split & Play CTA',
    (tester) async {
      const user = UserEntity(
        id: 'u_hero',
        email: 'hero@vowl.app',
        coins: 5000,
        pendingReferralCode: 'VOWL-9999',
        hasClaimedReferral: false,
      );

      await tester.pumpWidget(wrap(child: const HomeHeroLessonCard(user: user)));
      await tester.pumpAndSettle();

      expect(find.byType(BuddyAvatar), findsOneWidget);
      expect(find.byType(VowlSegmentedBar), findsOneWidget);
      expect(find.byType(VowlProgressBar), findsNothing);
      expect(find.textContaining('~2 min'), findsNothing);
      expect(find.text('+100 COINS · LV.1'), findsOneWidget);
      expect(find.text('4/10 new gear', findRichText: true), findsOneWidget);
      expect(find.text('0d · Start', findRichText: true), findsOneWidget);
      expect(find.text('0 of 10 levels'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);

      final ctaBtn = tester.widget<VowlBentoButton>(find.byType(VowlBentoButton));
      expect(ctaBtn.backgroundColor, AppColors.indigo600);
      expect(ctaBtn.foregroundColor, Colors.white);

      await tester.tap(find.byType(BuddyAvatar));
      await tester.pumpAndSettle();
      expect(pushedRoutes, contains(AppRouter.vowlMascotRoute));
    },
  );

  testWidgets('shows real phased STEP 1/3 · LEARN, 2x XP override, Buddy|Streak equal split, and Map navigation', (
    tester,
  ) async {
    const phasedUser = UserEntity(
      id: 'u_phased',
      email: 'phased@vowl.app',
      currentStreak: 4,
      completedLevels: {
        'flashcards': [1, 2],
      },
      recentActivities: [
        {'type': 'quest', 'gameType': 'flashcards'},
      ],
    );

    await tester.pumpWidget(wrap(child: const HomeHeroLessonCard(user: phasedUser)));
    await tester.pumpAndSettle();

    expect(find.text('STEP 1/3 · LEARN'), findsOneWidget);
    expect(find.text('2 of 10 levels'), findsOneWidget);
    expect(find.text('20%'), findsOneWidget);
    expect(find.text('4d · Play', findRichText: true), findsOneWidget);

    // Non-phased single-phase category (Grammar) + Premium user must NEVER show Unlock Toll Gate or STEP 1/3 · LEARN
    const grammarProUser = UserEntity(
      id: 'u_grammar',
      email: 'grammar@vowl.app',
      isPremium: true,
      currentStreak: 2,
      unlockedLevels: {'tenseMastery': 1},
      completedLevels: {
        'tenseMastery': [1, 2],
      },
      recentActivities: [
        {'type': 'quest', 'gameType': 'tenseMastery'},
      ],
    );
    await tester.pumpWidget(
      wrap(size: const Size(360, 800), child: const HomeHeroLessonCard(user: grammarProUser)),
    );
    await tester.pumpAndSettle();
    expect(find.text('STEP 1/3 · LEARN'), findsNothing);
    expect(find.text('Unlock Lesson 3'), findsNothing);
    expect(find.text('Play Lesson 3'), findsOneWidget);
    expect(find.text('LV.3 OF 200'), findsOneWidget);
    final buddyLine = find.text('4/10 unlocked', findRichText: true);
    expect(buddyLine, findsOneWidget);
    expect(tester.getRect(buddyLine).height, lessThan(22.0));
    TextSpan? countSpan;
    tester.widget<RichText>(buddyLine).text.visitChildren((span) {
      if (span is TextSpan && span.text == '4/10') countSpan = span;
      return true;
    });
    expect(countSpan?.style?.color, AppColors.emerald600);
    expect(find.text('2d · Play', findRichText: true), findsOneWidget);
    expect(
      tester.getRect(find.text('2d · Play', findRichText: true)).height,
      lessThan(22.0),
    );

    final user2x = UserEntity(
      id: 'u_2x',
      email: '2x@vowl.app',
      currentStreak: 6,
      lastStreakDate: '2026-12-18',
      doubleXPExpiry: DateTime.now().add(const Duration(hours: 2)),
      completedLevels: const {
        'flashcards': [1, 2],
      },
    );

    await tester.pumpWidget(
      wrap(theme: AppTheme.midnightTheme, child: HomeHeroLessonCard(user: user2x)),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('2×'), findsWidgets);
    expect(find.text('6d · Play', findRichText: true), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);
    final midnightBtn = tester.widget<VowlBentoButton>(find.byType(VowlBentoButton));
    expect(midnightBtn.backgroundColor, AppColors.indigo500);
    expect(midnightBtn.foregroundColor, Colors.white);

    await tester.tap(find.byIcon(Icons.local_fire_department_rounded));
    await tester.pumpAndSettle();
    expect(pushedRoutes, contains(AppRouter.streakRoute));

    await tester.pumpWidget(wrap(child: HomeHeroLessonCard(user: user2x)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
    expect(
      pushedRoutes.any((r) => r.startsWith(AppRouter.levelsRoute)),
      isTrue,
    );
  });

  testWidgets(
    'renders safely at 320x568 2.0x RTL Dark and 800x1280 without ellipsis or FittedBox<Text>',
    (tester) async {
      const user = UserEntity(
        id: 'u_layout',
        email: 'layout@vowl.app',
        currentStreak: 3,
      );

      for (final spec in [
        (size: const Size(320, 568), scale: 2.0, dir: TextDirection.rtl),
        (size: const Size(800, 1280), scale: 1.0, dir: TextDirection.ltr),
      ]) {
        await tester.pumpWidget(
          wrap(
            theme: AppTheme.darkTheme,
            size: spec.size,
            textScale: spec.scale,
            direction: spec.dir,
            child: const HomeHeroLessonCard(user: user),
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

  testWidgets('excludes magic_stars and claimed_chests from Hero earned stars badge', (
    tester,
  ) async {
    const user = UserEntity(
      id: 'u_stars',
      email: 'stars@vowl.app',
      completedLevels: {'flashcards': [1, 2]},
      starRatings: {
        'flashcards': {'1': 3, '2': 2, 'magic_stars': 1, 'claimed_chests': 5},
      },
      recentActivities: [
        {'type': 'quest', 'gameType': 'flashcards'},
      ],
    );

    await tester.pumpWidget(wrap(child: const HomeHeroLessonCard(user: user)));
    await tester.pumpAndSettle();

    expect(find.text('★ 5 · 20%'), findsOneWidget);
    expect(find.text('★ 11 · 20%'), findsNothing);
  });

  testWidgets('keeps segmented bar always 10 pieces and fills exact 3 of 10 when 13 of 20 completed', (
    tester,
  ) async {
    final user13 = UserEntity(
      id: 'u_13_of_20',
      email: '13@vowl.app',
      completedLevels: {
        'flashcards': List<int>.generate(13, (i) => i + 1),
      },
      starRatings: {
        'flashcards': {for (int i = 1; i <= 13; i++) '$i': 3},
      },
      recentActivities: const [
        {'type': 'quest', 'gameType': 'flashcards'},
      ],
    );

    await tester.pumpWidget(wrap(child: HomeHeroLessonCard(user: user13)));
    await tester.pumpAndSettle();

    expect(find.text('Lv.11–20 · 3 of 10'), findsOneWidget);
    expect(find.text('★ 39 · 30%'), findsOneWidget);
    final segBar = tester.widget<VowlSegmentedBar>(find.byType(VowlSegmentedBar));
    expect(segBar.segments, 10);
    expect((segBar.progress * segBar.segments).round(), 3);
  });
}
