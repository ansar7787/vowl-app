import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/home_hero_header.dart';
import 'package:vowl/features/home/presentation/widgets/home_trio_hud.dart';

class MockHapticService extends Mock implements HapticService {}

class MockLocaleService extends Mock implements LocaleService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockHapticService mockHaptic;
  late MockLocaleService mockLocale;
  late List<String> navigatedRoutes;

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    navigatedRoutes = [];
    mockHaptic = MockHapticService();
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

    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    di.sl.registerSingleton<HapticService>(mockHaptic);
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
  });

  Widget wrap({
    required UserEntity user,
    Key? coinsKey,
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
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: HomeHeroHeader(user: user, coinsKey: coinsKey),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.profileRoute,
          builder: (_, _) {
            navigatedRoutes.add(AppRouter.profileRoute);
            return const Scaffold(body: Text('Profile'));
          },
        ),
        GoRoute(
          path: AppRouter.streakRoute,
          builder: (_, _) {
            navigatedRoutes.add(AppRouter.streakRoute);
            return const Scaffold(body: Text('Streak'));
          },
        ),
        GoRoute(
          path: AppRouter.questCoinsRoute,
          builder: (_, _) {
            navigatedRoutes.add(AppRouter.questCoinsRoute);
            return const Scaffold(body: Text('Coins'));
          },
        ),
        GoRoute(
          path: AppRouter.translateRoute,
          builder: (_, _) {
            navigatedRoutes.add(AppRouter.translateRoute);
            return const Scaffold(body: Text('Translate'));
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
          key: UniqueKey(),
          theme: theme ?? AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
  }

  testWidgets(
    'renders flat 40dp squircle avatar with Translate label for short names and crisp pill',
    (tester) async {
      final coinsKey = GlobalKey();
      const user = UserEntity(
        id: 'u_aria',
        email: 'aria@vowl.app',
        displayName: 'Aria',
        currentStreak: 12,
        coins: 450,
        totalExp: 1050,
        streakFreezes: 2,
      );

      await tester.pumpWidget(wrap(user: user, coinsKey: coinsKey));
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      final avatar = tester.widget<UserAvatar>(find.byType(UserAvatar));
      expect(avatar.borderRadius, 11);
      expect(avatar.size, 42);
      expect(find.text('PRO'), findsNothing);
      expect(find.byType(HomeTrioHudCapsule), findsOneWidget);
      expect(find.text('Aria'), findsOneWidget);
      expect(find.text('Translate'), findsOneWidget);
      expect(find.text('Lv.5'), findsOneWidget);
      expect(find.text('50/250 XP'), findsOneWidget);
      expect(find.text('· Shield ×2'), findsOneWidget);
      expect(find.byIcon(Icons.local_fire_department_rounded), findsNothing);
      expect(find.text('12'), findsNothing);
      expect(find.text('450'), findsOneWidget);
    },
  );

  testWidgets('truncates displayName cleanly only after 22 characters', (
    tester,
  ) async {
    const user26 = UserEntity(
      id: 'u_26',
      email: 'long26@vowl.app',
      displayName: 'Alexandria Bartholomew Jr.',
    );

    await tester.pumpWidget(wrap(user: user26, size: const Size(360, 800)));
    await tester.pumpAndSettle();

    expect(find.text('Alexandria Bartholomew...'), findsOneWidget);
    expect(find.text('Alexandria Bartholomew Jr.'), findsNothing);
  });

  testWidgets('displays Gold frame without inline PRO badge so Level and XP stay on 1 line for Premium users', (
    tester,
  ) async {
    const proUser = UserEntity(
      id: 'u_pro',
      email: 'pro@vowl.app',
      displayName: 'Aarav',
      isPremium: true,
      coins: 1200,
      totalExp: 780,
    );

    await tester.pumpWidget(wrap(user: proUser, size: const Size(360, 800)));
    await tester.pumpAndSettle();

    expect(find.text('PRO'), findsNothing);
    expect(find.text('Lv.4'), findsOneWidget);
    expect(find.text('30/250 XP'), findsOneWidget);
    expect(
      (tester.getRect(find.text('Lv.4')).center.dy -
              tester.getRect(find.text('30/250 XP')).center.dy)
          .abs(),
      lessThan(2.0),
    );
    expect(find.text('Translate'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('navigates to coins and translate from Trio HUD and profile from avatar', (
    tester,
  ) async {
    final coinsKey = GlobalKey();
    const user = UserEntity(
      id: 'u_nav',
      email: 'nav@vowl.app',
      displayName: 'Aria',
      currentStreak: 3,
      coins: 1200,
    );

    await tester.pumpWidget(wrap(user: user, coinsKey: coinsKey));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(coinsKey));
    await tester.pumpAndSettle();
    expect(navigatedRoutes, contains(AppRouter.questCoinsRoute));

    await tester.pumpWidget(wrap(user: user, coinsKey: coinsKey));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Translate'));
    await tester.pumpAndSettle();
    expect(navigatedRoutes, contains(AppRouter.translateRoute));

    await tester.pumpWidget(wrap(user: user, coinsKey: coinsKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(UserAvatar));
    await tester.pumpAndSettle();
    expect(navigatedRoutes, contains(AppRouter.profileRoute));
  });

  testWidgets('keeps 20-char names and compact HUD pill aligned on Row 1 on 360x800', (
    tester,
  ) async {
    const longName = 'Alexandria Bartholomew';
    const user = UserEntity(
      id: 'u_long',
      email: 'long@vowl.app',
      displayName: longName,
    );

    await tester.pumpWidget(wrap(user: user, size: const Size(360, 800)));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final nameRect = tester.getRect(find.text(longName));
    final hudRect = tester.getRect(find.byType(HomeTrioHudCapsule));
    expect(nameRect.right, lessThanOrEqualTo(hudRect.left));
    expect(hudRect.top, lessThan(nameRect.bottom));
    expect(hudRect.height, lessThanOrEqualTo(42));
  });

  testWidgets('renders cleanly at 320x568 2.0x and 800x1280 RTL Dark', (
    tester,
  ) async {
    const user = UserEntity(
      id: 'u_rtl',
      email: 'rtl@vowl.app',
      displayName: 'Learner Name',
      currentStreak: 7,
      coins: 10500,
    );

    for (final spec in [
      (size: const Size(320, 568), scale: 2.0, dir: TextDirection.rtl),
      (size: const Size(800, 1280), scale: 2.0, dir: TextDirection.ltr),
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
  });

  testWidgets(
    'maintains Clean Swiss Bento surface/border tokens across Light, Dark, and Midnight',
    (tester) async {
      const standardUser = UserEntity(
        id: 'u_std_modes',
        email: 'std@vowl.app',
        displayName: 'Aarav',
        coins: 320,
      );
      const proUser = UserEntity(
        id: 'u_pro_modes',
        email: 'pro@vowl.app',
        displayName: 'Aarav',
        isPremium: true,
        coins: 320,
      );

      for (final entry in [
        (theme: AppTheme.lightTheme, tokens: AppColorTokens.light),
        (theme: AppTheme.darkTheme, tokens: AppColorTokens.dark),
        (theme: AppTheme.midnightTheme, tokens: AppColorTokens.midnight),
      ]) {
        for (final user in [standardUser, proUser]) {
          await tester.pumpWidget(
            wrap(user: user, theme: entry.theme, size: const Size(375, 812)),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          final hudDeco =
              tester
                  .widget<Container>(
                    find
                        .descendant(
                          of: find.byType(HomeTrioHudCapsule),
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
          expect(hudDeco.color, entry.tokens.surface);
          expect(hudDeco.border?.top.color, entry.tokens.border);
          if (!user.isPremium) {
            final avatar = tester.widget<UserAvatar>(find.byType(UserAvatar));
            expect(avatar.backgroundColor, entry.tokens.bentoCompartment);
          } else {
            expect(find.text('PRO'), findsNothing);
            expect(
              (tester.getRect(find.text('Lv.1')).center.dy -
                      tester.getRect(find.text('0/250 XP')).center.dy)
                  .abs(),
              lessThan(2.0),
            );
          }
        }
      }
    },
  );

  testWidgets('floors coin count accurately so 1,296 renders as 1.29k (never rounded up to 1.3k)', (
    tester,
  ) async {
    expect(HomeTrioHudCapsule.formatCompactCount(1296), '1.29k');
    expect(HomeTrioHudCapsule.formatCompactCount(1999), '1.99k');
    expect(HomeTrioHudCapsule.formatCompactCount(1200), '1.2k');
    expect(HomeTrioHudCapsule.formatCompactCount(1050), '1.05k');
    expect(HomeTrioHudCapsule.formatCompactCount(1000), '1k');
    expect(HomeTrioHudCapsule.formatCompactCount(10500), '10.5k');
    expect(HomeTrioHudCapsule.formatCompactCount(999), '999');

    const user1296 = UserEntity(
      id: 'u_1296',
      email: 'c1296@vowl.app',
      displayName: 'Maya',
      coins: 1296,
    );
    await tester.pumpWidget(wrap(user: user1296));
    await tester.pumpAndSettle();
    expect(find.text('1.29k'), findsOneWidget);
    expect(find.text('1.3k'), findsNothing);
  });
}
