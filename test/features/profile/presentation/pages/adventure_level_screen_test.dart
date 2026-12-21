import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/ad_reward_card.dart';
import 'package:vowl/core/presentation/widgets/modern_game_dialog.dart';
import 'package:vowl/core/presentation/widgets/vowl_hint_store_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/profile/presentation/pages/adventure_level_screen.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_milestone_dialog.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockProgressionBloc extends MockBloc<ProgressionEvent, ProgressionState>
    implements ProgressionBloc {}

class MockLocaleService extends Mock implements LocaleService {}

class MockHapticService extends Mock implements HapticService {}

class MockSoundService extends Mock implements SoundService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockProgressionBloc mockProgressionBloc;
  late MockLocaleService mockLocale;
  late MockHapticService mockHaptic;
  late MockSoundService mockSound;

  setUpAll(() {
    registerFallbackValue(const AuthRefreshUser());
    registerFallbackValue(const ProgressionClearMessageRequested());
    registerFallbackValue(const ProgressionClaimLevelMilestoneRequested(3, 75));
  });

  setUp(() {
    mockAuthBloc = MockAuthBloc();
    mockProgressionBloc = MockProgressionBloc();
    mockLocale = MockLocaleService();
    mockHaptic = MockHapticService();
    mockSound = MockSoundService();

    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockSound.playLevelComplete()).thenAnswer((_) async {});
    when(
      () => mockLocale.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer((inv) => inv.namedArguments[#fallback] as String? ?? '');

    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<SoundService>()) di.sl.unregister<SoundService>();
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);

    when(() => mockProgressionBloc.state).thenReturn(const ProgressionState());
  });

  tearDown(() {
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<SoundService>()) di.sl.unregister<SoundService>();
  });

  Widget buildHarness({
    required UserEntity? user,
    ThemeData? theme,
    Size viewport = const Size(390, 844),
    double textScale = 1.0,
    TextDirection textDirection = TextDirection.ltr,
    bool disableAnimations = true,
  }) {
    when(() => mockAuthBloc.state).thenReturn(
      user == null
          ? const AuthState.unauthenticated()
          : AuthState.authenticated(user),
    );

    final router = GoRouter(
      initialLocation: AppRouter.levelRoute,
      routes: [
        GoRoute(
          path: AppRouter.profileRoute,
          builder: (_, _) => const Scaffold(body: Text('PROFILE_SCREEN')),
        ),
        GoRoute(
          path: AppRouter.questCoinsRoute,
          builder: (_, _) => const Scaffold(body: Text('COINS_SCREEN')),
        ),
        GoRoute(
          path: AppRouter.adventureXPRoute,
          builder: (_, _) => const Scaffold(body: Text('XP_SCREEN')),
        ),
        GoRoute(
          path: AppRouter.levelRoute,
          builder: (_, _) => const AdventureLevelScreen(),
        ),
      ],
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: mockAuthBloc),
        BlocProvider<ProgressionBloc>.value(value: mockProgressionBloc),
      ],
      child: MaterialApp.router(
        theme: theme ?? AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) {
          final mq = MediaQuery.of(context).copyWith(
            size: viewport,
            textScaler: TextScaler.linear(textScale),
            disableAnimations: disableAnimations,
          );
          return Directionality(
            textDirection: textDirection,
            child: MediaQuery(data: mq, child: child!),
          );
        },
      ),
    );
  }

  testWidgets('unauthenticated user sees signed-out fallback and clean back', (
    tester,
  ) async {
    await tester.pumpWidget(buildHarness(user: null));
    await tester.pumpAndSettle();

    expect(find.text('Adventure Level'), findsOneWidget);
    expect(
      find.text('Sign in to view your level progression and milestones.'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(find.text('PROFILE_SCREEN'), findsOneWidget);
  });

  testWidgets('renders real rank tiers, XP meter, next bounty & header shortcuts', (
    tester,
  ) async {
    final l1User = UserEntity(
      id: 'u1',
      email: 'a@vowl.app',
      displayName: 'Lina',
      coins: 1250,
      totalExp: 120,
    );

    await tester.pumpWidget(buildHarness(user: l1User));
    await tester.pumpAndSettle();

    expect(find.text('ADVENTURE LEVEL'), findsOneWidget);
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text('EXPLORER'), findsOneWidget);
    expect(find.text('120 / 250 XP'), findsOneWidget);
    expect(find.text('48%'), findsOneWidget);
    expect(find.text('120 Total XP'), findsOneWidget);
    expect(find.text('Level 2'), findsOneWidget);
    expect(find.text('130 XP to go'), findsOneWidget);
    expect(find.text('Level 3'), findsOneWidget);
    expect(find.text('+75'), findsNWidgets(2));
    expect(find.text('1,250'), findsOneWidget);

    expect(find.text('GLOBAL RANK'), findsNothing);
    expect(find.text('MASTER EXPLORER'), findsNothing);
    expect(find.text('HINT SHOP'), findsNothing);
    expect(find.byType(VowlTactileCard), findsNothing);
    expect(find.byType(VowlHintStoreCard), findsNothing);
    expect(find.byType(AdRewardCard), findsNothing);

    await tester.tap(find.text('1,250'));
    await tester.pumpAndSettle();
    expect(find.text('COINS_SCREEN'), findsOneWidget);
  });

  testWidgets('XP Log shortcut navigates to /xp-details and shows boost + Scholar rank', (
    tester,
  ) async {
    final scholarUser = UserEntity(
      id: 'u27',
      email: 'b@vowl.app',
      displayName: 'Dev',
      coins: 90,
      totalExp: 26 * 250 + 50,
      doubleXPExpiry: DateTime.now().add(const Duration(hours: 2)),
    );

    await tester.pumpWidget(buildHarness(user: scholarUser));
    await tester.pumpAndSettle();

    expect(find.text('Level 27'), findsOneWidget);
    expect(find.text('SCHOLAR'), findsOneWidget);
    expect(find.text('2x XP'), findsOneWidget);

    await tester.tap(find.text('XP Log'));
    await tester.pumpAndSettle();
    expect(find.text('XP_SCREEN'), findsOneWidget);
  });

  testWidgets('perks compartment shows real Lvl 50/100/200 perks & VIP 3x status', (
    tester,
  ) async {
    final vipUser = UserEntity(
      id: 'u55',
      email: 'c@vowl.app',
      displayName: 'Maya',
      totalExp: 54 * 250,
      isPremium: true,
    );

    await tester.pumpWidget(buildHarness(user: vipUser));
    await tester.pumpAndSettle();

    expect(find.text('PASSIVE LEVEL PERKS'), findsOneWidget);
    expect(find.text('1/3 Unlocked'), findsOneWidget);
    expect(find.text('Auto Streak Shield'), findsOneWidget);
    expect(find.text('2x Quest Coins'), findsOneWidget);
    expect(find.text('Golden Scroll Access'), findsOneWidget);
    expect(find.text('VIP 3x'), findsOneWidget);
    expect(find.text('Unlocks at XP Level 200'), findsOneWidget);
    expect(find.text('Avatar Aura'), findsNothing);
  });

  testWidgets('priority bounty banner + milestone filters & claim dispatch work', (
    tester,
  ) async {
    final readyUser = UserEntity(
      id: 'u4',
      email: 'd@vowl.app',
      displayName: 'Ken',
      totalExp: 8 * 250,
      claimedLevelMilestones: const [3],
    );

    await tester.pumpWidget(buildHarness(user: readyUser));
    await tester.pumpAndSettle();

    expect(find.text('1 Ready · +200 Coins'), findsOneWidget);
    expect(find.text('Claim +200'), findsOneWidget);

    await tester.tap(find.text('Claim +200'));
    await tester.pump();
    verify(
      () => mockProgressionBloc.add(
        const ProgressionClaimLevelMilestoneRequested(8, 200),
      ),
    ).called(1);

    await tester.scrollUntilVisible(
      find.text('Ready (1)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ready (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Silver Vanguard'), findsOneWidget);
    expect(find.text('Gold Legend'), findsNothing);

    await tester.tap(find.text('Claimed (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Bronze Wings'), findsOneWidget);
    expect(find.text('Gold Legend'), findsNothing);
  });

  testWidgets('error progression message clears cleanly without dialog', (
    tester,
  ) async {
    final user = UserEntity(
      id: 'u-err',
      email: 'err@vowl.app',
      displayName: 'Sam',
      totalExp: 0,
    );

    whenListen(
      mockProgressionBloc,
      Stream<ProgressionState>.fromIterable([
        const ProgressionState(),
        const ProgressionState(message: 'already-claimed'),
      ]),
      initialState: const ProgressionState(),
    );

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => buildHarness(user: user),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(AdventureMilestoneDialog), findsNothing);
    expect(find.text('ALREADY CLAIMED'), findsOneWidget);
    verify(
      () => mockProgressionBloc.add(const ProgressionClearMessageRequested()),
    ).called(1);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('milestone claimed message opens Swiss Bento dialog & clears message', (
    tester,
  ) async {
    final readyUser = UserEntity(
      id: 'u5',
      email: 'e@vowl.app',
      displayName: 'Zoe',
      totalExp: 3 * 250,
    );

    whenListen(
      mockProgressionBloc,
      Stream<ProgressionState>.fromIterable([
        const ProgressionState(),
        const ProgressionState(message: 'progression.milestone_claimed:75'),
      ]),
      initialState: const ProgressionState(),
    );

    await tester.pumpWidget(buildHarness(user: readyUser));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(AdventureMilestoneDialog), findsOneWidget);
    expect(find.byType(ModernGameDialog), findsNothing);
    expect(find.text('Milestone Claimed'), findsOneWidget);
    expect(find.text('+75 Coins'), findsOneWidget);

    verify(
      () => mockProgressionBloc.add(const ProgressionClearMessageRequested()),
    ).called(1);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(AdventureMilestoneDialog), findsNothing);
  });

  testWidgets('renders cleanly across narrow 320x568 2.0x RTL, Midnight & Tablet', (
    tester,
  ) async {
    final deepUser = UserEntity(
      id: 'u210',
      email: 'f@vowl.app',
      displayName: 'Tariq',
      totalExp: 205 * 250,
      hasPermanentXPBoost: true,
      claimedLevelMilestones: const [3, 8, 15, 30, 50, 85, 130, 200],
    );

    await tester.pumpWidget(
      buildHarness(
        user: deepUser,
        theme: AppTheme.midnightTheme,
        viewport: const Size(320, 568),
        textScale: 2.0,
        textDirection: TextDirection.rtl,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('All Tiers Reached'), findsOneWidget);
    expect(find.text('1.1x XP'), findsOneWidget);

    await tester.pumpWidget(
      buildHarness(
        user: deepUser,
        theme: AppTheme.darkTheme,
        viewport: const Size(800, 1280),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
