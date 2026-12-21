import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';
import 'package:vowl/features/profile/presentation/pages/profile_screen.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_account_directory.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_activity_pair.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_hud_matrix.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_learning_matrix.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_passport_card.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}
class MockProfileBloc extends MockBloc<ProfileEvent, ProfileState> implements ProfileBloc {}
class MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState> implements EconomyBloc {}
class MockLocaleService extends Mock implements LocaleService {}
class MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockProfileBloc mockProfileBloc;
  late MockEconomyBloc mockEconomyBloc;
  late MockLocaleService mockLocale;
  late MockHapticService mockHaptic;

  final vipReadyUser = UserEntity(
    id: 'user-p1',
    email: 'learner@vowl.app',
    displayName: 'Aarav',
    coins: 420,
    keys: 2,
    currentStreak: 9,
    totalExp: 1320,
    isPremium: true,
    lastVipGiftDate: DateTime.now().subtract(const Duration(days: 2)),
    referralCode: 'VOWL-7K9A',
    duelWins: 3,
    duelLosses: 1,
    completedLevels: const {
      'flashcards': [1, 2, 3],
      'grammarQuest': [1],
    },
    starRatings: const {
      'flashcards': {'1': 3, '2': 2, '3': 3},
      'grammarQuest': {'1': 3},
    },
  );

  setUpAll(() {
    registerFallbackValue(const AuthReloadUser());
    registerFallbackValue(const ProfileClearMessage());
    registerFallbackValue(const EconomyClaimVipGiftRequested());
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mockAuthBloc = MockAuthBloc();
    mockProfileBloc = MockProfileBloc();
    mockEconomyBloc = MockEconomyBloc();
    mockLocale = MockLocaleService();
    mockHaptic = MockHapticService();

    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer((inv) => inv.namedArguments[#fallback] as String? ?? '');

    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<HapticService>(mockHaptic);

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(vipReadyUser));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream<AuthState>.empty());
    when(() => mockProfileBloc.state).thenReturn(const ProfileState());
    when(() => mockProfileBloc.stream).thenAnswer((_) => const Stream<ProfileState>.empty());
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(() => mockEconomyBloc.stream).thenAnswer((_) => const Stream<EconomyState>.empty());
  });

  tearDown(() {
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
  });

  Widget buildHarness({
    required ThemeData theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final router = GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
        for (final path in [
          AppRouter.settingsRoute,
          AppRouter.questCoinsRoute,
          AppRouter.streakRoute,
          AppRouter.progressDashboardRoute,
          AppRouter.trophyRoomRoute,
          AppRouter.referralRoute,
          AppRouter.levelRoute,
          AppRouter.adventureXPRoute,
          AppRouter.premiumRoute,
          AppRouter.vowlMascotRoute,
        ])
          GoRoute(path: path, builder: (_, _) => Scaffold(body: Text('route:$path'))),
      ],
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: mockAuthBloc),
        BlocProvider<ProfileBloc>.value(value: mockProfileBloc),
        BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
      ],
      child: MaterialApp.router(
        theme: theme,
        routerConfig: router,
        builder: (_, child) => MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
          child: Directionality(textDirection: textDirection, child: child!),
        ),
      ),
    );
  }

  testWidgets('renders ProfileShimmerLoading when AuthStatus is unknown', (tester) async {
    when(() => mockAuthBloc.state).thenReturn(const AuthState.unknown());
    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pump();
    expect(find.byType(ProfileShimmerLoading), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders Zero-Tab Clean Swiss Bento Profile with live stats & VIP claim', (
    tester,
  ) async {
    final registeredScroll = ScrollController();
    di.sl.registerSingleton<ScrollController>(registeredScroll, instanceName: 'profile');
    addTearDown(() async {
      if (di.sl.isRegistered<ScrollController>(instanceName: 'profile')) {
        di.sl.unregister<ScrollController>(instanceName: 'profile');
      }
      registeredScroll.dispose();
    });

    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pump();

    expect(find.byType(MeshGradientBackground), findsNothing);
    expect(find.byType(VowlTactileCard), findsNothing);
    expect(find.byType(ProfilePassportCard), findsOneWidget);
    expect(find.byType(ProfileHudMatrix), findsOneWidget);
    expect(find.byType(ProfileLearningMatrix), findsOneWidget);
    expect(find.byType(ProfileActivityPair), findsOneWidget);
    expect(find.byType(ProfileAccountDirectory), findsOneWidget);
    expect(registeredScroll.hasClients, isTrue);

    expect(find.text('Aarav'), findsOneWidget);
    expect(find.text('420'), findsOneWidget);
    expect(find.text('9d'), findsOneWidget);
    expect(find.text('11 ★'), findsOneWidget);
    expect(find.text('75% Win'), findsOneWidget);
    expect(find.text('+100'), findsOneWidget);

    await tester.tap(find.text('+100'));
    await tester.pump();
    verify(() => mockEconomyBloc.add(const EconomyClaimVipGiftRequested())).called(1);

    await tester.tap(find.bySemanticsLabel('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Display Name'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Riya');
    await tester.tap(find.text('Save Name'));
    await tester.pumpAndSettle();
    verify(() => mockProfileBloc.add(const ProfileUpdateDisplayNameRequested('Riya'))).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('survives 320x568@2.0x RTL Midnight & 800x1280 Dark + Invite copy', (tester) async {
    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map?)?['text'] as String?;
          }
          return null;
        });

    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() async {
      CustomSnackBar.dismissCurrent();
      await tester.binding.setSurfaceSize(null);
    });
    await tester.pumpWidget(
      buildHarness(
        theme: AppTheme.midnightTheme,
        size: const Size(320, 568),
        textScale: 2.0,
        textDirection: TextDirection.rtl,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(800, 1280));
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => buildHarness(
          theme: AppTheme.darkTheme,
          size: const Size(800, 1280),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Copy'));
    await tester.pump();
    expect(copiedText, 'VOWL-7K9A');
    CustomSnackBar.dismissCurrent();
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  });
}
