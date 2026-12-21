import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:mocktail/mocktail.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/services/in_app_purchase_service.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/payment_service.dart';
import 'package:vowl/core/utils/subscription_plans_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/premium/domain/entities/subscription_plan.dart';
import 'package:vowl/features/premium/presentation/pages/premium_screen.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_active_pass_card.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_bento_header.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_checkout_dock.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_payment_method_card.dart';
import 'package:vowl/features/premium/presentation/widgets/widgets.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}
class MockPaymentService extends Mock implements PaymentService {}
class MockSubscriptionPlansService extends Mock implements SubscriptionPlansService {}
class MockInternetConnection extends Mock implements InternetConnection {}
class MockInAppPurchase extends Mock implements InAppPurchase {}
class MockLocaleService extends Mock implements LocaleService {}
class MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockPaymentService mockPayment;
  late MockSubscriptionPlansService mockPlansService;
  late MockInternetConnection mockInternet;
  late MockInAppPurchase mockIap;
  late MockLocaleService mockLocale;
  late MockHapticService mockHaptic;

  void Function(PaymentSuccessResponse)? capturedOnSuccess;
  void Function(PaymentFailureResponse)? capturedOnFailure;

  const freeUser = UserEntity(id: 'prem-u1', email: 'pro@vowl.app', coins: 400);

  setUpAll(() {
    registerFallbackValue(const AuthReloadUser());
    registerFallbackValue(PurchaseParam(
      productDetails: ProductDetails(
        id: 'dummy',
        title: 'dummy',
        description: 'dummy',
        price: '\$1',
        rawPrice: 1,
        currencyCode: 'USD',
      ),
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
      ProductDetails(id: InAppPurchaseService.premiumWeekly, title: 'Weekly', description: '7d', price: '\$1.99', rawPrice: 1.99, currencyCode: 'USD'),
      ProductDetails(id: InAppPurchaseService.premiumMonthly, title: 'Monthly', description: '30d', price: '\$3.99', rawPrice: 3.99, currencyCode: 'USD'),
      ProductDetails(id: InAppPurchaseService.premiumYearly, title: 'Yearly', description: '365d', price: '\$19.99', rawPrice: 19.99, currencyCode: 'USD'),
    ];

    mockAuthBloc = MockAuthBloc();
    mockPayment = MockPaymentService();
    mockPlansService = MockSubscriptionPlansService();
    mockInternet = MockInternetConnection();
    mockLocale = MockLocaleService();
    mockHaptic = MockHapticService();

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(freeUser));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream<AuthState>.empty());
    when(() => mockInternet.hasInternetAccess).thenAnswer((_) async => true);
    when(() => mockPlansService.fetchPlans()).thenAnswer((_) async => const []);
    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(() => mockLocale.tr(any(), fallback: any(named: 'fallback'), args: any(named: 'args')))
        .thenAnswer((inv) => inv.namedArguments[#fallback] as String? ?? '');
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.heavy()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});

    when(
      () => mockPayment.init(
        onSuccess: any(named: 'onSuccess'),
        onFailure: any(named: 'onFailure'),
        onExternalWallet: any(named: 'onExternalWallet'),
      ),
    ).thenAnswer((inv) {
      capturedOnSuccess = inv.namedArguments[#onSuccess] as void Function(PaymentSuccessResponse);
      capturedOnFailure = inv.namedArguments[#onFailure] as void Function(PaymentFailureResponse);
    });
    when(
      () => mockPayment.purchaseSubscription(
        contact: any(named: 'contact'),
        email: any(named: 'email'),
        planId: any(named: 'planId'),
        days: any(named: 'days'),
        planName: any(named: 'planName'),
        currency: any(named: 'currency'),
      ),
    ).thenAnswer((_) async => true);
    when(
      () => mockPayment.upgradeToPremium(
        orderId: any(named: 'orderId'),
        paymentId: any(named: 'paymentId'),
        signature: any(named: 'signature'),
        days: any(named: 'days'),
      ),
    ).thenAnswer((_) async {});

    when(() => mockIap.buyNonConsumable(purchaseParam: any(named: 'purchaseParam'))).thenAnswer((_) async => true);
    when(() => mockIap.restorePurchases()).thenAnswer((_) async {});

    for (final fn in [
      () => { if (di.sl.isRegistered<AuthBloc>()) di.sl.unregister<AuthBloc>() },
      () => { if (di.sl.isRegistered<PaymentService>()) di.sl.unregister<PaymentService>() },
      () => { if (di.sl.isRegistered<SubscriptionPlansService>()) di.sl.unregister<SubscriptionPlansService>() },
      () => { if (di.sl.isRegistered<InternetConnection>()) di.sl.unregister<InternetConnection>() },
      () => { if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>() },
      () => { if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>() },
    ]) { fn(); }

    di.sl.registerSingleton<PaymentService>(mockPayment);
    di.sl.registerSingleton<SubscriptionPlansService>(mockPlansService);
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
    for (final fn in [
      () => { if (di.sl.isRegistered<PaymentService>()) di.sl.unregister<PaymentService>() },
      () => { if (di.sl.isRegistered<SubscriptionPlansService>()) di.sl.unregister<SubscriptionPlansService>() },
      () => { if (di.sl.isRegistered<InternetConnection>()) di.sl.unregister<InternetConnection>() },
      () => { if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>() },
      () => { if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>() },
    ]) { fn(); }
  });

  Widget buildHarness({
    required ThemeData theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.premiumRoute,
      routes: [
        GoRoute(path: AppRouter.premiumRoute, builder: (_, _) => const PremiumScreen()),
        GoRoute(path: AppRouter.homeRoute, builder: (_, _) => const Scaffold(body: Text('home'))),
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
            data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
            child: Directionality(textDirection: textDirection, child: child!),
          ),
        ),
      ),
    );
  }

  testWidgets('renders Clean Swiss Bento paywall (plans above perks + pinned dock) & executes Razorpay checkout', (
    tester,
  ) async {
    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pump();

    expect(find.byType(PremiumBentoHeader), findsOneWidget);
    expect(find.byType(PremiumHero), findsOneWidget);
    expect(find.byType(PremiumPlanCard), findsNWidgets(3));
    expect(find.byType(PremiumPaymentMethodCard), findsOneWidget);
    expect(find.byType(PremiumCheckoutDock), findsOneWidget);
    expect(find.text('Restore'), findsNothing);

    // Trigger Razorpay checkout & verify callback success overlay
    await tester.tap(find.textContaining('Continue ·'));
    await tester.pump();
    verify(
      () => mockPayment.purchaseSubscription(
        contact: '9876543210',
        email: 'pro@vowl.app',
        planId: 'monthly',
        days: 30,
        planName: 'Monthly',
        currency: 'INR',
      ),
    ).called(1);

    capturedOnSuccess!(PaymentSuccessResponse('pay_RZP1', 'ord_1', 'sig_1', {}));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(PremiumSuccessOverlay), findsOneWidget);
    expect(find.text('Ref: pay_RZP1'), findsOneWidget);
    verify(() => mockAuthBloc.add(const AuthReloadUser())).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('supports international Google Play Restore, offline error, and Razorpay failure recovery', (
    tester,
  ) async {
    InAppPurchaseService.testIsUserInIndiaOverride = false;
    when(() => mockInternet.hasInternetAccess).thenAnswer((_) async => false);

    await tester.pumpWidget(buildHarness(theme: AppTheme.darkTheme));
    await tester.pump();

    // Outside India: hides gateway switcher, shows Restore button
    expect(find.byType(PremiumPaymentMethodCard), findsNothing);
    expect(find.text('PAYMENT METHOD'), findsNothing);
    expect(find.text('Restore'), findsOneWidget);
    await tester.tap(find.text('Restore'));
    await tester.pump();
    verify(() => mockIap.restorePurchases()).called(1);
    InAppPurchaseService.instance.onPurchaseRestored?.call();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(PremiumSuccessOverlay), findsOneWidget);
    // Let pending restore timer finish cleanly
    await tester.pump(const Duration(seconds: 4));

    // Offline guard test
    await tester.pumpWidget(buildHarness(theme: AppTheme.darkTheme));
    await tester.pump();
    await tester.tap(find.textContaining('Continue ·'));
    await tester.pump();
    expect(find.byType(PremiumFailureOverlay), findsOneWidget);
    expect(find.textContaining('No internet connection'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();

    // Gateway failure callback test
    when(() => mockInternet.hasInternetAccess).thenAnswer((_) async => true);
    InAppPurchaseService.testIsUserInIndiaOverride = true;
    await tester.pumpWidget(buildHarness(theme: AppTheme.darkTheme));
    await tester.pump();
    await tester.tap(find.textContaining('Continue ·'));
    await tester.pump();
    capturedOnFailure!(PaymentFailureResponse(1, 'Bank declined', {}));
    await tester.pump();
    expect(find.text('Bank declined'), findsOneWidget);
  });

  testWidgets('renders Active Pro Pass without upfront plan fetch & lazily loads when Extend tapped + 320x568@2.0x RTL', (
    tester,
  ) async {
    final vipUser = freeUser.copyWith(
      isPremium: true,
      premiumExpiryDate: DateTime.now().add(const Duration(days: 15)),
    );
    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(vipUser));
    when(() => mockPlansService.fetchPlans()).thenAnswer(
      (_) async => const [
        SubscriptionPlan(id: 'yearly', name: 'Yearly', price: 999, oldPrice: 1799, days: 365, tag: 'BEST VALUE', color: '#10B981', displayOrder: 0),
      ],
    );

    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pump();
    expect(find.byType(PremiumActivePassCard), findsOneWidget);
    expect(find.byType(PremiumPlanCard), findsNothing);
    verifyNever(() => mockPlansService.fetchPlans());

    await tester.tap(find.text('Extend Membership'));
    await tester.pump();
    verify(() => mockPlansService.fetchPlans()).called(1);
    expect(find.byType(PremiumPlanCard), findsOneWidget);

    // Extreme stress test: 320x568 @ 2.0x RTL Midnight + 800x1280 tablet
    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(freeUser.copyWith(premiumExpiryDate: DateTime.now().subtract(const Duration(days: 2)))),
    );
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      buildHarness(theme: AppTheme.midnightTheme, size: const Size(320, 568), textScale: 2.0, textDirection: TextDirection.rtl),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(800, 1280));
    await tester.pumpWidget(buildHarness(theme: AppTheme.darkTheme, size: const Size(800, 1280)));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
