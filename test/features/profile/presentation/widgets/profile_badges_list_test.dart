import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/constants/badge_constants.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_badges_list.dart';

class MockLocaleService extends Mock implements LocaleService {}

class MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockLocaleService mockLocaleService;
  late MockHapticService mockHapticService;
  late List<String> navigatedRoutes;

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    navigatedRoutes = [];
    mockLocaleService = MockLocaleService();
    mockHapticService = MockHapticService();

    try {
      initLocaleServiceReference(mockLocaleService);
    } catch (_) {}

    when(() => mockLocaleService.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocaleService.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer((inv) {
      final fallback = inv.namedArguments[#fallback] as String?;
      return fallback ?? inv.positionalArguments.first as String;
    });

    when(() => mockHapticService.selection()).thenAnswer((_) async {});

    di.sl.allowReassignment = true;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    di.sl.registerSingleton<HapticService>(mockHapticService);
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
  });

  Widget buildSubject(UserEntity user, {ThemeData? theme}) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: SingleChildScrollView(child: ProfileBadgesList(user: user)),
          ),
        ),
        GoRoute(
          path: AppRouter.trophyRoomRoute,
          builder: (context, state) {
            navigatedRoutes.add(AppRouter.trophyRoomRoute);
            return const Scaffold(body: Text('Trophy Room Page'));
          },
        ),
        GoRoute(
          path: AppRouter.levelRoute,
          builder: (context, state) {
            navigatedRoutes.add(AppRouter.levelRoute);
            return const Scaffold(body: Text('Adventure Level Page'));
          },
        ),
      ],
    );

    return ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (context, _) => MaterialApp.router(
        theme: theme,
        routerConfig: router,
      ),
    );
  }

  group('BadgeConstants Progression Balance', () {
    test('uses balanced, strictly increasing levels achievable within app curriculum', () {
      final levels = BadgeConstants.badges.map((b) => b.minLevel!).toList();
      expect(levels, [3, 8, 15, 30, 50, 85, 130, 200]);

      for (var i = 1; i < levels.length; i++) {
        expect(levels[i], greaterThan(levels[i - 1]));
      }
      expect(levels.last, lessThanOrEqualTo(200));
    });
  });

  group('ProfileBadgesList Widget & UX Tests', () {
    testWidgets(
      'shows level progress for new user and opens detail sheet on card tap',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());

        const levelOneUser = UserEntity(
          id: 'u1',
          email: 'u1@vowl.app',
          totalExp: 100, // Level 1 (< Level 3 Bronze Wings = 500 XP)
        );

        await tester.pumpWidget(buildSubject(levelOneUser));
        await tester.pumpAndSettle();

        expect(find.text('0 of 8'), findsOneWidget);
        expect(find.text('BRONZE WINGS'), findsOneWidget);
        expect(find.text('LVL 1 / 3'), findsOneWidget);

        await tester.tap(find.text('BRONZE WINGS'));
        await tester.pumpAndSettle();

        expect(find.text('400 XP left'), findsOneWidget);
        expect(find.text('+75 Coins'), findsOneWidget);
        expect(find.text('View Adventure Level Road'), findsOneWidget);

        await tester.tap(find.text('View Adventure Level Road'));
        await tester.pumpAndSettle();
        expect(navigatedRoutes, contains(AppRouter.levelRoute));
      },
    );

    testWidgets(
      'highlights unclaimed coin reward CTA when user reaches Bronze Wings',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());

        const levelThreeUser = UserEntity(
          id: 'u3',
          email: 'u3@vowl.app',
          totalExp: 500, // Level 3 reached, milestone 3 unclaimed
          claimedLevelMilestones: [],
        );

        await tester.pumpWidget(buildSubject(levelThreeUser));
        await tester.pumpAndSettle();

        expect(find.text('1 of 8'), findsOneWidget);
        expect(find.text('CLAIM +75'), findsOneWidget);

        final claimChipText = tester.widget<Text>(find.text('CLAIM +75'));
        expect(claimChipText.style?.color, Colors.white);

        await tester.tap(find.text('CLAIM +75'));
        await tester.pumpAndSettle();
        expect(find.text('Claim +75 Coins in Adventure'), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly in Midnight theme at 320dp width with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());

        const claimedUser = UserEntity(
          id: 'u_mid',
          email: 'mid@vowl.app',
          totalExp: 2000, // Level 9 -> Bronze(3) + Silver(8) earned
          claimedLevelMilestones: [3, 8],
        );

        await tester.pumpWidget(
          buildSubject(
            claimedUser,
            theme: ThemeData(
              brightness: Brightness.dark,
              scaffoldBackgroundColor: Colors.black,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('2 of 8'), findsOneWidget);
        expect(find.text('GOLD LEGEND'), findsOneWidget);
      },
    );
  });
}
