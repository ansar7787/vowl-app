import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/ad_reward_card.dart';
import 'package:vowl/core/presentation/widgets/hint_ad_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_hint_store_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/profile/presentation/pages/quest_coins_screen.dart';
import 'package:vowl/features/profile/presentation/widgets/coin_bento_header.dart';
import 'package:vowl/features/profile/presentation/widgets/coin_ledger_card.dart';
import 'package:vowl/features/profile/presentation/widgets/coin_quick_matrix.dart';
import 'package:vowl/features/profile/presentation/widgets/coin_vault_hero_card.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}
class MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState> implements EconomyBloc {}
class MockLocaleService extends Mock implements LocaleService {}
class MockHapticService extends Mock implements HapticService {}
class MockAdService extends Mock implements AdService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockEconomyBloc mockEconomyBloc;
  late MockLocaleService mockLocale;
  late MockHapticService mockHaptic;
  late MockAdService mockAdService;

  final now = DateTime.now();
  final freeUser = UserEntity(
    id: 'coins-u1',
    email: 'coins@vowl.app',
    coins: 920,
    keys: 2,
    hintCount: 4,
    coinHistory: [
      {'titleKey': 'coin_history.ad_reward', 'amount': 20, 'isEarned': true, 'date': now.subtract(const Duration(minutes: 10)).toIso8601String()},
      {'titleKey': 'coin_history.purchased_hint_pack', 'amount': -200, 'isEarned': false, 'date': now.subtract(const Duration(hours: 2)).toIso8601String()},
    ],
  );

  setUpAll(() {
    registerFallbackValue(const AuthReloadUser());
    registerFallbackValue(const EconomyPurchaseHintRequested(200, hintAmount: 1));
    registerFallbackValue(const EconomyAddCoinsRequested(20));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mockAuthBloc = MockAuthBloc();
    mockEconomyBloc = MockEconomyBloc();
    mockLocale = MockLocaleService();
    mockHaptic = MockHapticService();
    mockAdService = MockAdService();

    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(any(), fallback: any(named: 'fallback'), args: any(named: 'args')),
    ).thenAnswer((inv) => inv.namedArguments[#fallback] as String? ?? '');

    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<AdService>()) di.sl.unregister<AdService>();
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<AdService>(mockAdService);

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(freeUser));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream<AuthState>.empty());
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(() => mockEconomyBloc.stream).thenAnswer((_) => const Stream<EconomyState>.empty());
  });

  tearDown(() {
    CustomSnackBar.dismissCurrent();
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<AdService>()) di.sl.unregister<AdService>();
  });

  Widget buildHarness({
    required ThemeData theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final router = GoRouter(
      initialLocation: '/coins-details',
      routes: [
        GoRoute(path: '/coins-details', builder: (_, _) => const VowlCoinsScreen()),
        for (final path in [AppRouter.streakRoute, AppRouter.referralRoute, AppRouter.levelRoute, AppRouter.profileRoute])
          GoRoute(path: path, builder: (_, _) => Scaffold(body: Text('route:$path'))),
      ],
    );
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: mockAuthBloc),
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

  testWidgets('renders Clean Swiss Bento Treasury with 7d cashflow, filterable ledger & hint sheet', (
    tester,
  ) async {
    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pumpAndSettle();

    expect(find.byType(VowlTactileCard), findsNothing);
    expect(find.byType(AdRewardCard), findsNothing);
    expect(find.byType(HintAdCard), findsNothing);
    expect(find.byType(VowlHintStoreCard), findsNothing);
    expect(find.byType(CoinBentoHeader), findsOneWidget);
    expect(find.byType(CoinVaultHeroCard), findsOneWidget);
    expect(find.byType(CoinQuickMatrix), findsOneWidget);
    expect(find.byType(CoinLedgerCard), findsOneWidget);

    expect(find.text('920'), findsOneWidget);
    expect(find.text('+20'), findsNWidgets(2)); // 7d Earned + ledger row
    expect(find.text('-200'), findsNWidgets(2)); // 7d Spent + ledger row

    await tester.tap(find.text('Earned'));
    await tester.pump();
    expect(find.text('Ad Reward'), findsOneWidget);
    expect(find.text('Purchased Hint Pack'), findsNothing);

    await tester.tap(find.text('Spent'));
    await tester.pump();
    expect(find.text('Purchased Hint Pack'), findsOneWidget);
    expect(find.text('Ad Reward'), findsNothing);

    await tester.tap(find.text('Hint Packs'));
    await tester.pumpAndSettle();
    expect(find.text('1 Hint'), findsOneWidget);
    await tester.tap(find.text('1 Hint'));
    await tester.pump();
    await tester.tap(find.text('Confirm · 200 Coins'));
    await tester.pumpAndSettle();
    verify(() => mockEconomyBloc.add(const EconomyPurchaseHintRequested(200, hintAmount: 1))).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('survives 320x568@2.0x RTL Midnight & 800x1280 Dark + VIP view', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      buildHarness(
        theme: AppTheme.midnightTheme,
        size: const Size(320, 568),
        textScale: 2.0,
        textDirection: TextDirection.rtl,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(freeUser.copyWith(isPremium: true)),
    );
    await tester.binding.setSurfaceSize(const Size(800, 1280));
    await tester.pumpWidget(
      buildHarness(theme: AppTheme.darkTheme, size: const Size(800, 1280)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unlimited Hints'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
