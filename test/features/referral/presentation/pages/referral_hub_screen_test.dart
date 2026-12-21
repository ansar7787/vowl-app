import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/referral/domain/entities/referral_info.dart';
import 'package:vowl/features/referral/domain/repositories/referral_repository.dart';
import 'package:vowl/features/referral/presentation/bloc/referral_cubit.dart';
import 'package:vowl/features/referral/presentation/pages/referral_hub_screen.dart';

class MockReferralRepository extends Mock implements ReferralRepository {}

class MockHapticService extends Mock implements HapticService {}

class MockAuthBloc extends Mock implements AuthBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockReferralRepository mockRepo;
  late MockHapticService mockHaptics;
  late MockAuthBloc mockAuthBloc;

  final nowUtc = DateTime.now().toUtc();
  final currentMonthKey =
      '${nowUtc.year}-${nowUtc.month.toString().padLeft(2, '0')}';
  final prevYear = nowUtc.month == 1 ? nowUtc.year - 1 : nowUtc.year;
  final prevMonth = nowUtc.month == 1 ? 12 : nowUtc.month - 1;
  final prevMonthKey = '$prevYear-${prevMonth.toString().padLeft(2, '0')}';

  final baseUser = UserEntity(
    id: 'user_me',
    email: 'me@vowl.app',
    displayName: 'Lex Ambassador',
    coins: 500,
    totalReferralsCount: 5,
    monthlyReferralsCount: 2,
    currentReferralMonthKey: currentMonthKey,
    referralCode: 'VOWL-AMBASSADOR',
  );

  final sampleLeaderboard = [
    const AmbassadorLeaderboardItem(
      userId: 'u1',
      displayName: 'Elena',
      referralCount: 14,
      rank: 1,
    ),
    const AmbassadorLeaderboardItem(
      userId: 'user_me',
      displayName: 'Lex Ambassador',
      referralCount: 2,
      rank: 2,
    ),
    const AmbassadorLeaderboardItem(
      userId: 'u3',
      displayName: 'Tariq',
      referralCount: 2,
      rank: 3,
    ),
    const AmbassadorLeaderboardItem(
      userId: 'u4',
      displayName: 'Yuki',
      referralCount: 1,
      rank: 4,
    ),
  ];

  setUpAll(() {
    registerFallbackValue(baseUser);
  });

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    mockRepo = MockReferralRepository();
    mockHaptics = MockHapticService();
    mockAuthBloc = MockAuthBloc();

    when(
      () => mockRepo.getOrCreateReferralCode(any()),
    ).thenAnswer((_) async => 'VOWL-AMBASSADOR');
    when(() => mockRepo.syncAmbassadorRewards(any())).thenAnswer((_) async => 0);
    when(
      () => mockRepo.getMonthlyAmbassadorLeaderboard(
        monthKey: any(named: 'monthKey'),
      ),
    ).thenAnswer((_) async => sampleLeaderboard);
    when(
      () => mockRepo.claimReferralCode(
        code: any(named: 'code'),
        user: any(named: 'user'),
      ),
    ).thenAnswer(
      (_) async => ReferralClaimResult.success(
        coinsAwarded: 100,
        vipDaysAwarded: 1,
        referrerName: 'Elena',
      ),
    );
    when(
      () => mockRepo.claimMonthlyAmbassadorReward(user: any(named: 'user')),
    ).thenAnswer(
      (_) async => AmbassadorRewardClaimResult.success(
        rank: 2,
        coinsAwarded: 0,
        vipDaysAwarded: 7,
        monthKey: prevMonthKey,
      ),
    );

    if (di.sl.isRegistered<ReferralCubit>()) {
      di.sl.unregister<ReferralCubit>();
    }
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    di.sl.registerFactory<ReferralCubit>(
      () => ReferralCubit(repository: mockRepo),
    );
    di.sl.registerSingleton<HapticService>(mockHaptics);

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(baseUser));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
  });

  tearDown(() {
    CustomSnackBar.resetDebounce();
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<ReferralCubit>()) {
      di.sl.unregister<ReferralCubit>();
    }
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
  });

  Widget buildSubject({
    ThemeData? theme,
    Size size = const Size(412, 915),
    TextDirection textDirection = TextDirection.ltr,
    double textScale = 1.0,
    String? initialInviteCode,
    int initialTab = 0,
  }) {
    // ScreenUtilInit wraps only so shared legacy CustomSnackBar (queued in
    // Section 20) can mount overlay toasts during test; Section 10 uses dp.
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, child) => child!,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Directionality(
          textDirection: textDirection,
          child: MaterialApp(
            theme: theme ?? AppTheme.lightTheme,
            home: BlocProvider<AuthBloc>.value(
              value: mockAuthBloc,
              child: ReferralHubScreen(
                initialInviteCode: initialInviteCode,
                initialTab: initialTab,
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('Clean-Slate ReferralHubScreen', () {
    testWidgets('renders hero code, real earned metrics, and zero anti-patterns', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text('Ambassador Hub'), findsOneWidget);
      expect(find.text('+100 Coins · +1 Day VIP'), findsOneWidget);
      expect(find.text('VOWL-AMBASSADOR'), findsOneWidget);
      expect(find.text('https://vowl.in/invite/VOWL-AMBASSADOR'), findsOneWidget);
      expect(find.text('VOWL-XXXX'), findsNothing);
      expect(find.text('+500 Coins · +5d VIP'), findsOneWidget);
      expect(find.text('Ranked #2 · View Cup'), findsOneWidget);

      expect(find.byType(VowlTactileCard), findsNothing);
      expect(find.byType(FittedBox), findsNothing);
    });

    testWidgets('renders neutral generating state when referral code is missing', (
      tester,
    ) async {
      final newUser = UserEntity(
        id: 'user_new',
        email: 'new@vowl.app',
        displayName: 'New User',
        referralCode: null,
      );
      when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(newUser));
      when(() => mockRepo.getOrCreateReferralCode(any())).thenAnswer((_) async => '');

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text('Generating your code...'), findsOneWidget);
      expect(find.text('VOWL-XXXX'), findsNothing);
    });

    testWidgets('friend pass renders pending and claimed states accurately', (
      tester,
    ) async {
      final pendingUser = UserEntity(
        id: 'u_p',
        email: 'p@vowl.app',
        displayName: 'Pending',
        pendingReferralCode: 'vowl-pal12',
        referralCode: 'VOWL-OWN1',
      );
      when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(pendingUser));

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text('Pass saved: VOWL-PAL12'), findsOneWidget);
      expect(find.text('Play Level 1'), findsOneWidget);

      final claimedUser = UserEntity(
        id: 'u_c',
        email: 'c@vowl.app',
        displayName: 'Claimed',
        hasClaimedReferral: true,
        referredBy: 'VOWL-ELENA1',
        referralCode: 'VOWL-OWN2',
      );
      when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(claimedUser));

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(
        find.text('Invited via VOWL-ELENA1 · +100 Coins & VIP unlocked'),
        findsOneWidget,
      );
    });

    testWidgets('auto-opens prefilled claim dialog from deep link and submits', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(initialInviteCode: 'VOWL-DEEP9'));
      await tester.pumpAndSettle();

      expect(find.text('Enter Invite Code'), findsOneWidget);
      expect(find.text('VOWL-DEEP9'), findsOneWidget);

      await tester.tap(find.text('Apply Code'));
      await tester.pumpAndSettle();

      verify(
        () => mockRepo.claimReferralCode(code: 'VOWL-DEEP9', user: baseUser),
      ).called(1);
    });

    testWidgets('switches to Monthly Cup, docks standing at top, and handles claim', (
      tester,
    ) async {
      final winnerUser = UserEntity(
        id: 'user_me',
        email: 'me@vowl.app',
        displayName: 'Lex Ambassador',
        totalReferralsCount: 5,
        monthlyReferralsCount: 2,
        currentReferralMonthKey: prevMonthKey,
        referralCode: 'VOWL-AMBASSADOR',
      );
      when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(winnerUser));

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ranked #2 · View Cup'));
      await tester.pumpAndSettle();

      expect(find.text('Last Month\'s Prize Ready'), findsOneWidget);
      expect(find.text('#2'), findsAtLeastNWidgets(1));
      expect(find.text('Yuki'), findsOneWidget);
      expect(find.text('200 Coins'), findsOneWidget);

      await tester.tap(find.text('Claim Prize'));
      await tester.pumpAndSettle();

      verify(() => mockRepo.claimMonthlyAmbassadorReward(user: winnerUser)).called(1);
    });

    testWidgets('renders empty Monthly Cup prompt and jumps back to Invite tab', (
      tester,
    ) async {
      when(
        () => mockRepo.getMonthlyAmbassadorLeaderboard(
          monthKey: any(named: 'monthKey'),
        ),
      ).thenAnswer((_) async => []);

      await tester.pumpWidget(buildSubject(initialTab: 1));
      await tester.pumpAndSettle();

      expect(find.text('Lead This Month\'s Cup'), findsOneWidget);
      await tester.tap(find.text('Invite First Friend'));
      await tester.pumpAndSettle();

      expect(find.text('VOWL-AMBASSADOR'), findsOneWidget);
    });

    testWidgets('adapts to Dark, Midnight, 320px RTL scaled, and Tablet layouts', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(theme: AppTheme.darkTheme));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(buildSubject(theme: AppTheme.midnightTheme));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        buildSubject(
          size: const Size(320, 568),
          textDirection: TextDirection.rtl,
          textScale: 1.4,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(buildSubject(size: const Size(800, 1280)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
