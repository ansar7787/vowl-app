import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/key_shop_bottom_sheet.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/domain/usecases/add_golden_key.dart';
import 'package:vowl/features/auth/domain/usecases/purchase_golden_key.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}
class MockPurchaseGoldenKey extends Mock implements PurchaseGoldenKey {}
class MockAddGoldenKey extends Mock implements AddGoldenKey {}
class MockAdService extends Mock implements AdService {}
class MockLocaleService extends Mock implements LocaleService {}
class MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockPurchaseGoldenKey mockBuyKey;
  late MockAddGoldenKey mockAddKey;
  late MockAdService mockAdService;
  late MockLocaleService mockLocale;
  late MockHapticService mockHaptic;

  const richUser = UserEntity(id: 'key-u1', email: 'key@vowl.app', coins: 400, keys: 1);

  setUpAll(() {
    registerFallbackValue(const AuthReloadUser());
    registerFallbackValue(const PurchaseGoldenKeyParams(cost: 150));
    registerFallbackValue(const AddGoldenKeyParams(amount: 1));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VowlMotion.lowAnimationModeOverride.value = true;
    mockAuthBloc = MockAuthBloc();
    mockBuyKey = MockPurchaseGoldenKey();
    mockAddKey = MockAddGoldenKey();
    mockAdService = MockAdService();
    mockLocale = MockLocaleService();
    mockHaptic = MockHapticService();

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(richUser));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream<AuthState>.empty());
    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(() => mockLocale.tr(any(), fallback: any(named: 'fallback'), args: any(named: 'args')))
        .thenAnswer((inv) => inv.namedArguments[#fallback] as String? ?? '');
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockBuyKey.call(any())).thenAnswer((_) async => const Right(null));
    when(() => mockAddKey.call(any())).thenAnswer((_) async => const Right(null));

    if (di.sl.isRegistered<PurchaseGoldenKey>()) di.sl.unregister<PurchaseGoldenKey>();
    if (di.sl.isRegistered<AddGoldenKey>()) di.sl.unregister<AddGoldenKey>();
    if (di.sl.isRegistered<AdService>()) di.sl.unregister<AdService>();
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    di.sl.registerSingleton<PurchaseGoldenKey>(mockBuyKey);
    di.sl.registerSingleton<AddGoldenKey>(mockAddKey);
    di.sl.registerSingleton<AdService>(mockAdService);
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<HapticService>(mockHaptic);
    try { initLocaleServiceReference(mockLocale); } catch (_) {}
  });

  tearDown(() {
    if (di.sl.isRegistered<PurchaseGoldenKey>()) di.sl.unregister<PurchaseGoldenKey>();
    if (di.sl.isRegistered<AddGoldenKey>()) di.sl.unregister<AddGoldenKey>();
    if (di.sl.isRegistered<AdService>()) di.sl.unregister<AdService>();
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
  });

  Widget buildHost({ThemeData? theme, Size size = const Size(375, 812), double scale = 1.0}) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (ctx, _) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => KeyShopBottomSheet.show(context: ctx),
                child: const Text('OpenKeyShop'),
              ),
            ),
          ),
        ),
        GoRoute(path: AppRouter.premiumRoute, builder: (_, _) => const Scaffold(body: Text('route:/premium'))),
      ],
    );
    return BlocProvider<AuthBloc>.value(
      value: mockAuthBloc,
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp.router(
          theme: theme ?? AppTheme.lightTheme,
          routerConfig: router,
          builder: (_, child) => MediaQuery(
            data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
        ),
      ),
    );
  }

  testWidgets('unlocks Golden Key with 150 Coins & claims key via rewarded ad', (tester) async {
    when(
      () => mockAdService.showRewardedAd(
        context: any(named: 'context'),
        isPremium: any(named: 'isPremium'),
        onUserEarnedReward: any(named: 'onUserEarnedReward'),
        onDismissed: any(named: 'onDismissed'),
      ),
    ).thenAnswer((inv) async {
      (inv.namedArguments[#onUserEarnedReward] as Function(RewardItem))(RewardItem(1, 'key'));
      await (inv.namedArguments[#onDismissed] as Future<void> Function())();
    });

    await tester.pumpWidget(buildHost());
    await tester.tap(find.text('OpenKeyShop'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Unlock 1 Key · 150 Coins'));
    await tester.pumpAndSettle();
    verify(() => mockBuyKey.call(const PurchaseGoldenKeyParams(cost: 150))).called(1);
    expect(find.text('Golden Key Unlocked!'), findsOneWidget);
    await tester.tap(find.text('Got It'));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Watch Ad +1 Key'));
    await tester.pumpAndSettle();
    verify(() => mockAddKey.call(const AddGoldenKeyParams(amount: 1))).called(1);
    expect(find.text('Reward Unlocked!'), findsOneWidget);
  });

  testWidgets('guides low-coin learner straight to Store & survives 320x568@2.0x Midnight', (
    tester,
  ) async {
    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(richUser.copyWith(coins: 80)),
    );
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(buildHost(theme: AppTheme.midnightTheme, size: const Size(320, 568), scale: 2.0));
    await tester.tap(find.text('OpenKeyShop'));
    await tester.pumpAndSettle();

    expect(find.text('Need 70 more Coins · Open Store'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
