import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/home/presentation/pages/main_wrapper.dart';

class MockLocaleService extends Mock implements LocaleService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockLocaleService mockLocaleService;
  late ScrollController homeScrollController;
  late ScrollController gamesScrollController;
  late ScrollController leaderboardScrollController;
  late ScrollController profileScrollController;

  setUpAll(() {
    mockLocaleService = MockLocaleService();
    try {
      initLocaleServiceReference(mockLocaleService);
    } catch (_) {}
  });

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = false;
    reset(mockLocaleService);

    when(() => mockLocaleService.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocaleService.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer(
      (inv) =>
          inv.namedArguments[#fallback] as String? ??
          inv.positionalArguments.first as String,
    );

    homeScrollController = ScrollController();
    gamesScrollController = ScrollController();
    leaderboardScrollController = ScrollController();
    profileScrollController = ScrollController();

    if (di.sl.isRegistered<ScrollController>(instanceName: 'home')) {
      di.sl.unregister<ScrollController>(instanceName: 'home');
    }
    if (di.sl.isRegistered<ScrollController>(instanceName: 'games')) {
      di.sl.unregister<ScrollController>(instanceName: 'games');
    }
    if (di.sl.isRegistered<ScrollController>(instanceName: 'leaderboard')) {
      di.sl.unregister<ScrollController>(instanceName: 'leaderboard');
    }
    if (di.sl.isRegistered<ScrollController>(instanceName: 'profile')) {
      di.sl.unregister<ScrollController>(instanceName: 'profile');
    }
    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }

    di.sl.registerSingleton<ScrollController>(
      homeScrollController,
      instanceName: 'home',
    );
    di.sl.registerSingleton<ScrollController>(
      gamesScrollController,
      instanceName: 'games',
    );
    di.sl.registerSingleton<ScrollController>(
      leaderboardScrollController,
      instanceName: 'leaderboard',
    );
    di.sl.registerSingleton<ScrollController>(
      profileScrollController,
      instanceName: 'profile',
    );
    di.sl.registerSingleton<LocaleService>(mockLocaleService);
  });

  tearDown(() {
    if (di.sl.isRegistered<ScrollController>(instanceName: 'home')) {
      di.sl.unregister<ScrollController>(instanceName: 'home');
    }
    if (di.sl.isRegistered<ScrollController>(instanceName: 'games')) {
      di.sl.unregister<ScrollController>(instanceName: 'games');
    }
    if (di.sl.isRegistered<ScrollController>(instanceName: 'leaderboard')) {
      di.sl.unregister<ScrollController>(instanceName: 'leaderboard');
    }
    if (di.sl.isRegistered<ScrollController>(instanceName: 'profile')) {
      di.sl.unregister<ScrollController>(instanceName: 'profile');
    }
    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }
    homeScrollController.dispose();
    gamesScrollController.dispose();
    leaderboardScrollController.dispose();
    profileScrollController.dispose();
    VowlMotion.lowAnimationModeOverride.value = false;
  });

  GoRouter createTestRouter({String initialLocation = '/home'}) {
    return GoRouter(
      initialLocation: initialLocation,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainWrapper(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (context, state) => ListView(
                    controller: di.sl<ScrollController>(instanceName: 'home'),
                    children: List.generate(
                      40,
                      (i) => SizedBox(height: 60, child: Text('Home Item $i')),
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/games',
                  builder: (context, state) => ListView(
                    controller: di.sl<ScrollController>(instanceName: 'games'),
                    children: List.generate(
                      40,
                      (i) => SizedBox(height: 60, child: Text('Games Item $i')),
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/ranks',
                  builder: (context, state) => ListView(
                    controller: di.sl<ScrollController>(
                      instanceName: 'leaderboard',
                    ),
                    children: [
                      const Text('Ranks Screen Content'),
                      ...List.generate(
                        40,
                        (i) =>
                            SizedBox(height: 60, child: Text('Ranks Item $i')),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (context, state) => ListView(
                    controller: di.sl<ScrollController>(
                      instanceName: 'profile',
                    ),
                    children: [
                      const Text('Profile Screen Content'),
                      ...List.generate(
                        40,
                        (i) => SizedBox(
                          height: 60,
                          child: Text('Profile Item $i'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget createWidgetUnderTest({GoRouter? router, ThemeData? theme}) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          routerConfig: router ?? createTestRouter(),
          theme: theme ?? ThemeData.light(),
        );
      },
    );
  }

  Future<void> pumpMainWrapper(
    WidgetTester tester, {
    GoRouter? router,
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());

    await tester.pumpWidget(
      createWidgetUnderTest(router: router, theme: theme),
    );
    await tester.pumpAndSettle();
  }

  group('Group 1: Initial Shell Rendering & Active Indicator', () {
    testWidgets(
      'renders MainWrapper with 4 navigation items and Home tab active initially',
      (tester) async {
        await pumpMainWrapper(tester);

        expect(find.byType(MainWrapper), findsOneWidget);
        expect(find.text('Home Item 0'), findsOneWidget);

        // All 4 modern Lucide icons are rendered
        expect(find.byIcon(LucideIcons.home), findsOneWidget);
        expect(find.byIcon(LucideIcons.gamepad2), findsOneWidget);
        expect(find.byIcon(LucideIcons.trophy), findsOneWidget);
        expect(find.byIcon(LucideIcons.user), findsOneWidget);

        // Labels are rendered in stacked layout for immediate legibility
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Games'), findsOneWidget);
        expect(find.text('Ranks'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);

        // Home is selected
        final homeSemantics = find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Home' &&
              w.properties.selected == true,
        );
        expect(homeSemantics, findsOneWidget);
      },
    );

    testWidgets(
      'renders Clean Swiss Bento docked rail with 1px top hairline across Light, Dark, and Midnight without blur or tactile lip',
      (tester) async {
        for (final entry in [
          (theme: AppTheme.lightTheme, tokens: AppColorTokens.light),
          (theme: AppTheme.darkTheme, tokens: AppColorTokens.dark),
          (theme: AppTheme.midnightTheme, tokens: AppColorTokens.midnight),
        ]) {
          await pumpMainWrapper(tester, theme: entry.theme);

          final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
          expect(scaffold.extendBody, isFalse);
          expect(find.byType(BackdropFilter), findsNothing);
          expect(tester.takeException(), isNull);

          final navMaterial = tester
              .widgetList<Material>(
                find.descendant(
                  of: find.byKey(const ValueKey('vowl_bottom_nav_bar_root')),
                  matching: find.byType(Material),
                ),
              )
              .firstOrNull;
          if (navMaterial != null) {
            expect(navMaterial.color, entry.tokens.surface);
          }

          final barMat = tester.widget<Material>(
            find
                .ancestor(
                  of: find.text('Home'),
                  matching: find.byType(Material),
                )
                .first,
          );
          expect(barMat.color, entry.tokens.surface);

          final hairlineBox = tester.widget<DecoratedBox>(
            find
                .descendant(
                  of: find.byWidget(barMat),
                  matching: find.byType(DecoratedBox),
                )
                .first,
          );
          final dec = hairlineBox.decoration as BoxDecoration;
          expect(dec.border, Border(top: BorderSide(color: entry.tokens.border, width: 1.0)));

          final activeIndigo = entry.theme.brightness == Brightness.dark
              ? AppColors.indigo400
              : AppColors.indigo600;
          final topBarFinder = find.byWidgetPredicate((w) {
            if (w is! Container) return false;
            final d = w.decoration;
            return d is BoxDecoration &&
                d.color == activeIndigo &&
                w.constraints?.maxWidth == 32.0 &&
                w.constraints?.maxHeight == 2.5;
          });
          expect(topBarFinder, findsOneWidget);

          final microDividers = find.byWidgetPredicate((w) {
            if (w is! Container) return false;
            return w.color == entry.tokens.divider &&
                w.constraints?.maxWidth == 1.0 &&
                w.constraints?.maxHeight == 16.0;
          });
          expect(microDividers, findsNWidgets(3));
        }
      },
    );
  });

  group('Group 2: Tab Switching & Branch Navigation', () {
    testWidgets(
      'tapping Games tab switches branch to /games and updates active pill',
      (tester) async {
        await pumpMainWrapper(tester);

        final gamesTab = find.bySemanticsLabel('Games');
        expect(gamesTab, findsOneWidget);

        await tester.tap(gamesTab);
        await tester.pumpAndSettle();

        expect(find.text('Games Item 0'), findsOneWidget);
        expect(find.byIcon(LucideIcons.gamepad2), findsOneWidget);
        expect(find.text('Games'), findsOneWidget);

        // Games tab is now selected, Home is not
        final gamesSemantics = find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Games' &&
              w.properties.selected == true,
        );
        expect(gamesSemantics, findsOneWidget);

        final homeSemantics = find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Home' &&
              w.properties.selected == false,
        );
        expect(homeSemantics, findsOneWidget);
      },
    );

    testWidgets(
      'tapping Ranks tab switches branch to /ranks and updates active pill',
      (tester) async {
        await pumpMainWrapper(tester);

        final ranksTab = find.bySemanticsLabel('Ranks');
        expect(ranksTab, findsOneWidget);

        await tester.tap(ranksTab);
        await tester.pumpAndSettle();

        expect(find.text('Ranks Screen Content'), findsOneWidget);
        expect(find.byIcon(LucideIcons.trophy), findsOneWidget);
        expect(find.text('Ranks'), findsOneWidget);

        // Ranks tab is now selected
        final ranksSemantics = find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Ranks' &&
              w.properties.selected == true,
        );
        expect(ranksSemantics, findsOneWidget);
      },
    );

    testWidgets(
      'tapping Profile tab switches branch to /profile and updates active pill',
      (tester) async {
        await pumpMainWrapper(tester);

        final profileTab = find.bySemanticsLabel('Profile');
        expect(profileTab, findsOneWidget);

        await tester.tap(profileTab);
        await tester.pumpAndSettle();

        expect(find.text('Profile Screen Content'), findsOneWidget);
        expect(find.byIcon(LucideIcons.user), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);

        // Profile tab is now selected
        final profileSemantics = find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Profile' &&
              w.properties.selected == true,
        );
        expect(profileSemantics, findsOneWidget);
      },
    );

    testWidgets(
      'navigating across tabs in sequence maintains shell state cleanly',
      (tester) async {
        await pumpMainWrapper(tester);

        // Tap Games
        await tester.tap(find.bySemanticsLabel('Games'));
        await tester.pumpAndSettle();
        expect(find.text('Games Item 0'), findsOneWidget);

        // Tap Ranks
        await tester.tap(find.bySemanticsLabel('Ranks'));
        await tester.pumpAndSettle();
        expect(find.text('Ranks Screen Content'), findsOneWidget);

        // Tap Profile
        await tester.tap(find.bySemanticsLabel('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('Profile Screen Content'), findsOneWidget);

        // Tap Home
        await tester.tap(find.bySemanticsLabel('Home'));
        await tester.pumpAndSettle();
        expect(find.text('Home Item 0'), findsOneWidget);
        expect(find.byIcon(LucideIcons.home), findsOneWidget);

        final homeSemantics = find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Home' &&
              w.properties.selected == true,
        );
        expect(homeSemantics, findsOneWidget);
      },
    );
  });

  group('Group 3: Scroll-to-Top on Active Tab Re-Tap', () {
    testWidgets(
      're-tapping active Home tab animates homeScrollController to 0.0',
      (tester) async {
        await pumpMainWrapper(tester);

        // Scroll down Home list
        homeScrollController.jumpTo(300);
        await tester.pumpAndSettle();
        expect(homeScrollController.offset, 300);

        // Re-tap active Home tab
        final homeTab = find.bySemanticsLabel('Home');
        await tester.tap(homeTab);
        await tester.pumpAndSettle();

        // Should have animated to top 0.0
        expect(homeScrollController.offset, 0.0);
      },
    );

    testWidgets(
      're-tapping active Games tab animates gamesScrollController to 0.0',
      (tester) async {
        await pumpMainWrapper(tester);

        // Switch to Games tab
        await tester.tap(find.bySemanticsLabel('Games'));
        await tester.pumpAndSettle();

        // Scroll down Games list
        gamesScrollController.jumpTo(250);
        await tester.pumpAndSettle();
        expect(gamesScrollController.offset, 250);

        // Re-tap active Games tab
        final gamesTab = find.bySemanticsLabel('Games');
        await tester.tap(gamesTab);
        await tester.pumpAndSettle();

        // Should have animated to top 0.0
        expect(gamesScrollController.offset, 0.0);
      },
    );

    testWidgets(
      're-tapping active Ranks tab animates leaderboardScrollController to 0.0',
      (tester) async {
        await pumpMainWrapper(tester);

        // Switch to Ranks tab
        await tester.tap(find.bySemanticsLabel('Ranks'));
        await tester.pumpAndSettle();

        // Scroll down Ranks list
        leaderboardScrollController.jumpTo(250);
        await tester.pumpAndSettle();
        expect(leaderboardScrollController.offset, 250);

        // Re-tap active Ranks tab
        final ranksTab = find.bySemanticsLabel('Ranks');
        await tester.tap(ranksTab);
        await tester.pumpAndSettle();

        // Should have animated to top 0.0
        expect(leaderboardScrollController.offset, 0.0);
      },
    );

    testWidgets(
      're-tapping active Profile tab animates profileScrollController to 0.0',
      (tester) async {
        await pumpMainWrapper(tester);

        // Switch to Profile tab
        await tester.tap(find.bySemanticsLabel('Profile'));
        await tester.pumpAndSettle();

        // Scroll down Profile list
        profileScrollController.jumpTo(250);
        await tester.pumpAndSettle();
        expect(profileScrollController.offset, 250);

        // Re-tap active Profile tab
        final profileTab = find.bySemanticsLabel('Profile');
        await tester.tap(profileTab);
        await tester.pumpAndSettle();

        // Should have animated to top 0.0
        expect(profileScrollController.offset, 0.0);
      },
    );

    testWidgets(
      're-tapping tab when scroll controller is unregistered does not throw exception',
      (tester) async {
        await pumpMainWrapper(tester);

        // Unregister home scroll controller
        di.sl.unregister<ScrollController>(instanceName: 'home');

        final homeTab = find.bySemanticsLabel('Home');
        await tester.tap(homeTab);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Group 4: Accessibility & Semantics', () {
    testWidgets('nav items expose proper Semantics button and selected state', (
      tester,
    ) async {
      await pumpMainWrapper(tester);

      final homeFinder = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.button == true &&
            w.properties.selected == true &&
            w.properties.label == 'Home',
      );
      expect(homeFinder, findsOneWidget);

      final gamesFinder = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.button == true &&
            w.properties.selected == false &&
            w.properties.label == 'Games',
      );
      expect(gamesFinder, findsOneWidget);

      final ranksFinder = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.button == true &&
            w.properties.selected == false &&
            w.properties.label == 'Ranks',
      );
      expect(ranksFinder, findsOneWidget);

      final profileFinder = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.button == true &&
            w.properties.selected == false &&
            w.properties.label == 'Profile',
      );
      expect(profileFinder, findsOneWidget);
    });

    testWidgets('maintains 48dp minimum touch target floor on all items', (
      tester,
    ) async {
      await pumpMainWrapper(tester);

      final constrainedContainers = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.constraints?.minWidth != null &&
            w.constraints!.minWidth >= 48.0 &&
            w.constraints?.minHeight != null &&
            w.constraints!.minHeight >= 48.0,
      );

      // At least 4 nav item tap targets meeting the 48dp floor
      expect(constrainedContainers, findsAtLeastNWidgets(4));
    });
  });

  group('Group 5: Responsive Layouts & Themes', () {
    testWidgets(
      'renders without RenderFlex overflow on small mobile viewport (320x568)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        expect(find.byType(MainWrapper), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('renders cleanly on large tablet viewport (800x1280)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.byType(MainWrapper), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'renders cleanly under 2.0x accessibility text scaling in 320x568 RTL without overflow or ellipsis',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: createWidgetUnderTest(theme: AppTheme.darkTheme),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MainWrapper), findsOneWidget);
        expect(tester.takeException(), isNull);
        for (final text in tester.widgetList<Text>(find.byType(Text))) {
          expect(text.overflow, isNot(TextOverflow.ellipsis));
        }
      },
    );

    testWidgets('renders cleanly in Dark Theme mode', (tester) async {
      await pumpMainWrapper(tester, theme: ThemeData.dark());

      expect(find.byType(MainWrapper), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'renders cleanly in Midnight Theme mode (black scaffold background)',
      (tester) async {
        await pumpMainWrapper(
          tester,
          theme: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: Colors.black,
          ),
        );

        expect(find.byType(MainWrapper), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Group 6: Navigation Hygiene & System Back', () {
    testWidgets('keeps nav icons free of notification dots and switches back to Home on system pop', (
      tester,
    ) async {
      final router = createTestRouter(initialLocation: '/ranks');
      await pumpMainWrapper(tester, router: router);

      final strayDot = find.byWidgetPredicate((w) {
        if (w is! Container) return false;
        final d = w.decoration;
        return d is BoxDecoration &&
            d.shape == BoxShape.circle &&
            w.constraints?.maxWidth != null &&
            w.constraints!.maxWidth <= 10.0;
      });
      expect(strayDot, findsNothing);
      expect(find.text('Ranks Screen Content'), findsOneWidget);

      final handled = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(handled, isTrue);
      expect(find.text('Home Item 0'), findsOneWidget);
    });
  });
}
