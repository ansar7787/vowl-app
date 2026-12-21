import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/domain/usecases/claim_badge_reward.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/profile/presentation/pages/trophy_room_screen.dart';
import 'package:vowl/features/profile/presentation/widgets/next_in_reach_radar.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_badge_grid_card.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_bento_header.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_dossier_sheet.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_filter_bar.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_vault_summary_card.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}
class MockClaimBadgeReward extends Mock implements ClaimBadgeReward {}
class MockLocaleService extends Mock implements LocaleService {}
class MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockClaimBadgeReward mockClaim;
  late MockLocaleService mockLocale;
  late MockHapticService mockHaptic;

  const activeUser = UserEntity(
    id: 'tr-u1',
    email: 'tr@vowl.app',
    badges: ['novice_speaking', 'streak_7'],
    claimedBadgeRewards: ['streak_7'],
    unlockedLevels: {'vocabulary': 20},
  );

  setUpAll(() {
    registerFallbackValue(const AuthReloadUser());
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VowlMotion.lowAnimationModeOverride.value = true;
    mockAuthBloc = MockAuthBloc();
    mockClaim = MockClaimBadgeReward();
    mockLocale = MockLocaleService();
    mockHaptic = MockHapticService();

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(activeUser));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream<AuthState>.empty());
    when(() => mockClaim.call(any())).thenAnswer((_) async => const Right(null));
    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(() => mockLocale.tr(any(), fallback: any(named: 'fallback'), args: any(named: 'args')))
        .thenAnswer((inv) => inv.namedArguments[#fallback] as String? ?? '');
    when(() => mockHaptic.selection()).thenAnswer((_) async {});

    if (di.sl.isRegistered<AuthBloc>()) di.sl.unregister<AuthBloc>();
    if (di.sl.isRegistered<ClaimBadgeReward>()) di.sl.unregister<ClaimBadgeReward>();
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    di.sl.registerSingleton<AuthBloc>(mockAuthBloc);
    di.sl.registerSingleton<ClaimBadgeReward>(mockClaim);
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<HapticService>(mockHaptic);
    try { initLocaleServiceReference(mockLocale); } catch (_) {}
  });

  tearDown(() {
    CustomSnackBar.dismissCurrent();
    if (di.sl.isRegistered<AuthBloc>()) di.sl.unregister<AuthBloc>();
    if (di.sl.isRegistered<ClaimBadgeReward>()) di.sl.unregister<ClaimBadgeReward>();
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
  });

  Widget buildHarness({
    required ThemeData theme,
    Size size = const Size(375, 812),
    double scale = 1.0,
    TextDirection dir = TextDirection.ltr,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.trophyRoomRoute,
      routes: [
        GoRoute(path: AppRouter.trophyRoomRoute, builder: (_, _) => const TrophyRoomScreen()),
        GoRoute(path: AppRouter.homeRoute, builder: (_, _) => const Scaffold(body: Text('home'))),
        GoRoute(path: AppRouter.gamesRoute, builder: (_, _) => const Scaffold(body: Text('games'))),
        GoRoute(
          path: AppRouter.categoryGamesRoute,
          builder: (_, st) => Scaffold(body: Text('cat:${st.uri.queryParameters['category']}')),
        ),
      ],
    );
    return BlocProvider<AuthBloc>.value(
      value: mockAuthBloc,
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp.router(
          theme: theme,
          routerConfig: router,
          builder: (_, child) => MediaQuery(
            data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
            child: Directionality(textDirection: dir, child: child!),
          ),
        ),
      ),
    );
  }

  testWidgets('renders Clean Swiss Bento Trophy Room, claims bounty in Dossier & switches filters', (
    tester,
  ) async {
    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pumpAndSettle();

    expect(find.byType(VowlTactileCard), findsNothing);
    expect(find.byType(TrophyBentoHeader), findsOneWidget);
    expect(find.byType(TrophyVaultSummaryCard), findsOneWidget);
    expect(find.byType(NextInReachRadar), findsOneWidget);
    expect(find.byType(TrophyFilterBar), findsOneWidget);
    expect(find.byType(TrophyBadgeGridCard), findsWidgets);

    // Unclaimed bounty quick-claim strip opens Dossier & claims novice_speaking
    expect(find.text('1 Trophy Bounty Ready'), findsOneWidget);
    await tester.tap(find.text('Claim ›'));
    await tester.pumpAndSettle();
    expect(find.text('Claim Bounty'), findsOneWidget);

    await tester.tap(find.text('Claim Bounty'));
    await tester.pump(const Duration(milliseconds: 50));
    verify(() => mockClaim.call('novice_speaking')).called(1);
    expect(find.text('Bounty Claimed'), findsOneWidget);
    CustomSnackBar.dismissCurrent();

    await tester.tap(
      find.descendant(
        of: find.byType(TrophyDossierSheet),
        matching: find.byIcon(Icons.close_rounded),
      ),
    );
    await tester.pumpAndSettle();

    // Filter to Legendary & back to Standard
    await tester.tap(find.text('Legendary (0/10)'));
    await tester.pump();
    expect(find.text('No legendary trophies unlocked yet.'), findsOneWidget);

    await tester.tap(find.text('Standard (2/40)'));
    await tester.pump();
    expect(find.text('No legendary trophies unlocked yet.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('routes NextInReachRadar to closest skill category & survives 320x568@2.0x RTL + 800x1280', (
    tester,
  ) async {
    await tester.pumpWidget(buildHarness(theme: AppTheme.darkTheme));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NextInReachRadar));
    await tester.pumpAndSettle();
    expect(find.text('cat:vocabulary'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      buildHarness(theme: AppTheme.midnightTheme, size: const Size(320, 568), scale: 2.0, dir: TextDirection.rtl),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(800, 1280));
    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme, size: const Size(800, 1280)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
