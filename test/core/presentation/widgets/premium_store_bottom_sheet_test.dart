import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:mocktail/mocktail.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/premium_store_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/premium_store_pack_card.dart';
import 'package:vowl/core/services/in_app_purchase_service.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/coin_packs_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/payment_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_failure_overlay.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_success_overlay.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}
class MockPaymentService extends Mock implements PaymentService {}
class MockCoinPacksService extends Mock implements CoinPacksService {}
class MockInternetConnection extends Mock implements InternetConnection {}
class MockInAppPurchase extends Mock implements InAppPurchase {}
class MockLocaleService extends Mock implements LocaleService {}
class MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockPaymentService mockPayment;
  late MockCoinPacksService mockPacks;
  late MockInternetConnection mockInternet;
  late MockInAppPurchase mockIap;
  late MockLocaleService mockLocale;
  late MockHapticService mockHaptic;
  void Function(PaymentSuccessResponse)? capturedOnSuccess;

  const freeUser = UserEntity(id: 'store-u1', email: 'store@vowl.app', coins: 650, keys: 3);

  setUpAll(() {
    registerFallbackValue(const AuthReloadUser());
    registerFallbackValue(PurchaseParam(
      productDetails: ProductDetails(id: 'dummy', title: 'dummy', description: 'dummy', price: '\$1', rawPrice: 1, currencyCode: 'USD'),
    ));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({'user_payment_contact': '9876543210'});
    VowlMotion.lowAnimationModeOverride.value = true;
    InAppPurchaseService.testIsUserInIndiaOverride = true;
    InAppPurchaseService.testShouldUseIAPOverride = false;
    mockIap = MockInAppPurchase();
    InAppPurchaseService.testIapInstance = mockIap;
    InAppPurchaseService.instance.products = [
      ProductDetails(id: InAppPurchaseService.coinPack100, title: 'Starter', description: 'Coins', price: '\$0.99', rawPrice: 0.99, currencyCode: 'USD'),
    ];

    mockAuthBloc = MockAuthBloc();
    mockPayment = MockPaymentService();
    mockPacks = MockCoinPacksService();
    mockInternet = MockInternetConnection();
    mockLocale = MockLocaleService();
    mockHaptic = MockHapticService();

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(freeUser));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream<AuthState>.empty());
    when(() => mockInternet.hasInternetAccess).thenAnswer((_) async => true);
    when(() => mockPacks.fetchPacks()).thenAnswer((_) async => const []);
    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(() => mockLocale.tr(any(), fallback: any(named: 'fallback'), args: any(named: 'args')))
        .thenAnswer((inv) => inv.namedArguments[#fallback] as String? ?? '');
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockPayment.init(onSuccess: any(named: 'onSuccess'), onFailure: any(named: 'onFailure'), onExternalWallet: any(named: 'onExternalWallet')))
        .thenAnswer((inv) => capturedOnSuccess = inv.namedArguments[#onSuccess] as void Function(PaymentSuccessResponse));
    when(() => mockPayment.createOrder(packId: any(named: 'packId')))
        .thenAnswer((_) async => {'orderId': 'ord_store_1', 'amount': 900, 'currency': 'INR'});
    when(() => mockPayment.openCheckout(
          amount: any(named: 'amount'),
          contact: any(named: 'contact'),
          email: any(named: 'email'),
          orderId: any(named: 'orderId'),
          currency: any(named: 'currency'),
          description: any(named: 'description'),
        )).thenReturn(true);
    when(() => mockPayment.verifyCoinPurchase(
          orderId: any(named: 'orderId'),
          paymentId: any(named: 'paymentId'),
          signature: any(named: 'signature'),
          coins: any(named: 'coins'),
          keys: any(named: 'keys'),
          packId: any(named: 'packId'),
        )).thenAnswer((_) async {});

    if (di.sl.isRegistered<PaymentService>()) di.sl.unregister<PaymentService>();
    if (di.sl.isRegistered<CoinPacksService>()) di.sl.unregister<CoinPacksService>();
    if (di.sl.isRegistered<InternetConnection>()) di.sl.unregister<InternetConnection>();
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    di.sl.registerSingleton<PaymentService>(mockPayment);
    di.sl.registerSingleton<CoinPacksService>(mockPacks);
    di.sl.registerSingleton<InternetConnection>(mockInternet);
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<HapticService>(mockHaptic);
    try { initLocaleServiceReference(mockLocale); } catch (_) {}
  });

  tearDown(() {
    CustomSnackBar.dismissCurrent();
    InAppPurchaseService.testIsUserInIndiaOverride = null;
    InAppPurchaseService.testShouldUseIAPOverride = null;
    InAppPurchaseService.testIapInstance = null;
    InAppPurchaseService.instance.products = [];
    if (di.sl.isRegistered<PaymentService>()) di.sl.unregister<PaymentService>();
    if (di.sl.isRegistered<CoinPacksService>()) di.sl.unregister<CoinPacksService>();
    if (di.sl.isRegistered<InternetConnection>()) di.sl.unregister<InternetConnection>();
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
                onPressed: () => PremiumStoreBottomSheet.show(context: ctx),
                child: const Text('OpenStore'),
              ),
            ),
          ),
        ),
        GoRoute(path: AppRouter.premiumRoute, builder: (_, _) => const Scaffold(body: Text('route:/premium'))),
      ],
    );
    return BlocProvider<AuthBloc>.value(
      value: mockAuthBloc,
      child: MaterialApp.router(
        theme: theme ?? AppTheme.lightTheme,
        routerConfig: router,
        builder: (_, child) => MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    );
  }

  testWidgets('displays Coin/Key packs, verifies Razorpay purchase & shows shared SuccessOverlay', (
    tester,
  ) async {
    await tester.pumpWidget(buildHost());
    await tester.tap(find.text('OpenStore'));
    await tester.pumpAndSettle();

    expect(find.byType(PremiumStorePackCard), findsNWidgets(3));
    expect(find.text('Starter Pack'), findsOneWidget);

    await tester.tap(find.text('Starter Pack'));
    await tester.pump();
    verify(() => mockPayment.createOrder(packId: 'starter_pack')).called(1);

    capturedOnSuccess!(PaymentSuccessResponse('pay_COIN1', 'ord_store_1', 'sig', {}));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(PremiumSuccessOverlay), findsOneWidget);
    expect(find.text('SUPPLIES CREDITED'), findsOneWidget);
    expect(find.text('Ref: pay_COIN1'), findsOneWidget);
    verify(() => mockAuthBloc.add(const AuthReloadUser())).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows offline FailureOverlay, routes Go Pro to /premium & survives 320x568@2.0x Midnight', (
    tester,
  ) async {
    when(() => mockInternet.hasInternetAccess).thenAnswer((_) async => false);
    await tester.pumpWidget(buildHost(theme: AppTheme.darkTheme));
    await tester.tap(find.text('OpenStore'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Starter Pack'));
    await tester.pump();
    expect(find.byType(PremiumFailureOverlay), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();

    await tester.tap(find.textContaining('Save with Vowl Pro'));
    await tester.pumpAndSettle();
    expect(find.text('route:/premium'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(buildHost(theme: AppTheme.midnightTheme, size: const Size(320, 568), scale: 2.0));
    await tester.tap(find.text('OpenStore'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
