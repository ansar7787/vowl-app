import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/error/failures.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/star_vault_bottom_sheet.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_rewards.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockLocaleService extends Mock implements LocaleService {}

class MockUpdateUserRewards extends Mock implements UpdateUserRewards {}

class MockAdService extends Mock implements AdService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockLocaleService mockLocaleService;
  late MockUpdateUserRewards mockUpdateUserRewards;
  late MockAdService mockAdService;

  const testUser = UserEntity(
    id: 'user_star_vault',
    email: 'aria@vowl.app',
    displayName: 'Aria',
  );

  setUpAll(() {
    registerFallbackValue(
      const UpdateUserRewardsParams(
        gameType: 'flashcards',
        level: 1,
        xpIncrease: 0,
        coinIncrease: 0,
      ),
    );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VowlMotion.lowAnimationModeOverride.value = true;
    mockLocaleService = MockLocaleService();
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
    ).thenAnswer(
      (inv) =>
          inv.namedArguments[#fallback] as String? ??
          inv.positionalArguments.first as String,
    );

    mockAuthBloc = MockAuthBloc();
    mockUpdateUserRewards = MockUpdateUserRewards();
    mockAdService = MockAdService();

    when(() => mockAdService.isRewardedAdLoaded).thenReturn(false);

    di.sl.allowReassignment = true;
    if (di.sl.isRegistered<UpdateUserRewards>()) {
      di.sl.unregister<UpdateUserRewards>();
    }
    di.sl.registerLazySingleton<UpdateUserRewards>(() => mockUpdateUserRewards);

    if (di.sl.isRegistered<AdService>()) {
      di.sl.unregister<AdService>();
    }
    di.sl.registerLazySingleton<AdService>(() => mockAdService);
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
  });

  Widget createWidgetUnderTest({
    Color primaryColor = Colors.deepPurple,
    ThemeData? theme,
  }) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (context, child) {
        return MaterialApp(
          theme: theme,
          home: BlocProvider<AuthBloc>.value(
            value: mockAuthBloc,
            child: Scaffold(
              body: StarVaultBottomSheet(
                gameType: 'flashcards',
                primaryColor: primaryColor,
              ),
            ),
          ),
        );
      },
    );
  }

  group('StarVaultBottomSheet Tests', () {
    testWidgets(
      'displays Vault Stars title and 650 total stars with breakdown when user has magic stars',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());

        final vaultUser = testUser.copyWith(
          starRatings: {
            'flashcards': {
              '1': 3,
              '2': 3,
              // Gameplay stars = 6
              'magic_stars': 100,
              // Total = 106
            },
          },
        );

        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(vaultUser));

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        // 1. Vault Stars label
        expect(find.text('Vault Stars'), findsOneWidget);

        // 2. Total stars = 106
        expect(find.text('106'), findsOneWidget);

        // 3. Breakdown pill shows gameplay stars and bonus stars
        expect(find.text('6 Game + 100 Bonus'), findsOneWidget);
      },
    );

    testWidgets('omits bonus breakdown pill when magic_stars is 0', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      final pureUser = testUser.copyWith(
        starRatings: {
          'flashcards': {
            '1': 3,
            '2': 3,
            '3': 2,
            // Gameplay stars = 8, no magic stars
          },
        },
      );

      when(
        () => mockAuthBloc.state,
      ).thenReturn(AuthState.authenticated(pureUser));

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('Vault Stars'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);

      // Breakdown pill should not be shown
      expect(find.textContaining('Bonus'), findsNothing);
    });

    testWidgets(
      'enforces sequential chest claiming and keeps sheet open after collect',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());

        final twoChestsReadyUser = testUser.copyWith(
          starRatings: {
            'flashcards': {'1': 35, 'claimed_chests': 0},
          },
        );
        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(twoChestsReadyUser));
        when(
          () => mockUpdateUserRewards.call(any()),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        expect(find.text('OPEN'), findsOneWidget);
        expect(find.text('IN ORDER'), findsOneWidget);

        // Tapping queued chest #2 warns to open chest #1 first and makes no grant call.
        await tester.tap(find.text('IN ORDER'));
        await tester.pumpAndSettle();
        expect(find.text('OPEN EARLIER CHEST FIRST'), findsOneWidget);
        verifyNever(() => mockUpdateUserRewards.call(any()));

        await tester.tap(find.text('GOT IT'));
        await tester.pumpAndSettle();

        // Tapping chest #1 claims tier 1, emits AuthRefreshUser, and stays on sheet after COLLECT.
        await tester.tap(find.text('OPEN'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        verify(
          () => mockUpdateUserRewards.call(
            any(
              that: isA<UpdateUserRewardsParams>().having(
                (p) => p.claimChestTier,
                'claimChestTier',
                1,
              ),
            ),
          ),
        ).called(1);
        verify(() => mockAuthBloc.add(const AuthRefreshUser())).called(1);
        expect(find.text('CHEST UNLOCKED!'), findsOneWidget);

        await tester.tap(find.text('COLLECT'));
        await tester.pumpAndSettle();

        expect(find.text('CHEST UNLOCKED!'), findsNothing);
        expect(find.byType(StarVaultBottomSheet), findsOneWidget);
      },
    );

    testWidgets(
      'shows daily limit reached when all 5 daily star ad claims are exhausted',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());

        final today = DateTime.now().toIso8601String().split('T')[0];
        SharedPreferences.setMockInitialValues({'reward_claims_stars_$today': 5});

        final lockedUser = testUser.copyWith(
          starRatings: {
            'flashcards': {'1': 5},
          },
        );
        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(lockedUser));

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        expect(find.text('Daily Limit Reached'), findsOneWidget);
        expect(find.text('Watch Ad for +2 Magic Stars'), findsNothing);
      },
    );

    testWidgets(
      'renders cleanly in Midnight theme at 320dp width and ensures >= 4.5:1 button fill',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());

        // Bright neon cyan from Dark Mode accent palette must be darkened for white foregrounds.
        const neonCyan = Color(0xFF00D8F0);
        final resolvedFill = StarVaultBottomSheet.resolveButtonFill(neonCyan);
        final contrast = 1.05 / (resolvedFill.computeLuminance() + 0.05);
        expect(contrast, greaterThanOrEqualTo(4.5));

        final vaultUser = testUser.copyWith(
          starRatings: {
            'flashcards': {'1': 16},
          },
        );
        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(vaultUser));

        await tester.pumpWidget(
          createWidgetUnderTest(
            primaryColor: neonCyan,
            theme: ThemeData(
              brightness: Brightness.dark,
              scaffoldBackgroundColor: Colors.black,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byIcon(Icons.close_rounded), findsOneWidget);
        expect(find.text('OPEN'), findsOneWidget);
      },
    );

    testWidgets(
      'shows Max Vault state when all 100 chests have been claimed',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());

        final maxUser = testUser.copyWith(
          starRatings: {
            'flashcards': {'1': 3000, 'claimed_chests': 100},
          },
        );
        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(maxUser));

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        expect(find.text('Max'), findsOneWidget);
        expect(find.text('All chests opened!'), findsOneWidget);
        expect(find.text('Watch Ad for +2 Magic Stars'), findsNothing);
      },
    );
  });
}
