import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/premium_store_bottom_sheet.dart';
import 'package:vowl/core/services/in_app_purchase_service.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/coin_packs_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/payment_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockHapticService extends Mock implements HapticService {}

class MockLocaleService extends Mock implements LocaleService {}

class MockAppLogger extends Mock implements AppLogger {}

class MockPaymentService extends Mock implements PaymentService {}

class MockCoinPacksService extends Mock implements CoinPacksService {}

class MockSoundService extends Mock implements SoundService {}

class MockInternetConnection extends Mock implements InternetConnection {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockHapticService mockHapticService;
  late MockLocaleService mockLocaleService;
  late MockAppLogger mockLogger;
  late MockPaymentService mockPaymentService;
  late MockCoinPacksService mockCoinPacksService;
  late MockSoundService mockSoundService;
  late MockInternetConnection mockInternetConnection;

  Function(PaymentSuccessResponse)? capturedOnSuccess;
  Function(PaymentFailureResponse)? capturedOnFailure;

  final baseUser = UserEntity(
    id: 'user_store_123',
    email: 'store.tester@vowl.app',
    displayName: 'Store Tester',
    coins: 15450,
    hintCount: 5,
    isPremium: false,
  );

  setUpAll(() {
    registerFallbackValue(const AuthReloadUser());
  });

  setUp(() async {
    InAppPurchaseService.testIsUserInIndiaOverride = true;
    InAppPurchaseService.testShouldUseIAPOverride = false;
    SharedPreferences.setMockInitialValues({
      'user_payment_contact': '+919876543210',
    });

    mockAuthBloc = MockAuthBloc();
    mockHapticService = MockHapticService();
    mockLocaleService = MockLocaleService();
    mockLogger = MockAppLogger();
    mockPaymentService = MockPaymentService();
    mockCoinPacksService = MockCoinPacksService();
    mockSoundService = MockSoundService();
    mockInternetConnection = MockInternetConnection();
    capturedOnSuccess = null;
    capturedOnFailure = null;

    when(
      () => mockAuthBloc.state,
    ).thenReturn(AuthState.authenticated(baseUser));
    when(
      () => mockAuthBloc.stream,
    ).thenAnswer((_) => Stream.value(AuthState.authenticated(baseUser)));

    when(() => mockHapticService.selection()).thenAnswer((_) async {});
    when(() => mockHapticService.light()).thenAnswer((_) async {});
    when(() => mockHapticService.success()).thenAnswer((_) async {});
    when(() => mockHapticService.error()).thenAnswer((_) async {});

    when(
      () => mockSoundService.playCoinTally(count: any(named: 'count')),
    ).thenAnswer((_) async {});

    when(() => mockCoinPacksService.fetchPacks()).thenAnswer((_) async => []);
    when(
      () => mockInternetConnection.hasInternetAccess,
    ).thenAnswer((_) async => true);

    when(
      () => mockPaymentService.init(
        onSuccess: any(named: 'onSuccess'),
        onFailure: any(named: 'onFailure'),
        onExternalWallet: any(named: 'onExternalWallet'),
      ),
    ).thenAnswer((invocation) {
      capturedOnSuccess =
          invocation.namedArguments[#onSuccess]
              as Function(PaymentSuccessResponse);
      capturedOnFailure =
          invocation.namedArguments[#onFailure]
              as Function(PaymentFailureResponse);
    });

    when(
      () => mockLocaleService.tr(
        any(),
        args: any(named: 'args'),
        fallback: any(named: 'fallback'),
      ),
    ).thenAnswer((invocation) {
      final key = invocation.positionalArguments[0] as String;
      final args = (invocation.namedArguments[#args] as List<String>?) ?? [];
      final fallback = invocation.namedArguments[#fallback] as String?;
      var text = fallback ?? key;
      for (var i = 0; i < args.length; i++) {
        text = text.replaceAll('{$i}', args[i]);
      }
      return text;
    });

    Future<void> registerSingleton<T extends Object>(T instance) async {
      if (di.sl.isRegistered<T>()) {
        await di.sl.unregister<T>();
      }
      di.sl.registerSingleton<T>(instance);
    }

    await registerSingleton<HapticService>(mockHapticService);
    await registerSingleton<LocaleService>(mockLocaleService);
    initLocaleServiceReference(mockLocaleService);
    await registerSingleton<PaymentService>(mockPaymentService);
    await registerSingleton<CoinPacksService>(mockCoinPacksService);
    await registerSingleton<AppLogger>(mockLogger);
    await registerSingleton<SoundService>(mockSoundService);
    await registerSingleton<InternetConnection>(mockInternetConnection);
  });

  tearDown(() {
    InAppPurchaseService.testIsUserInIndiaOverride = null;
    InAppPurchaseService.testShouldUseIAPOverride = null;
  });

  double contrastRatioWithWhite(Color bg) => 1.05 / (bg.computeLuminance() + 0.05);

  Widget buildSheetHarness({
    Size screenSize = const Size(390, 844),
    ThemeData? theme,
  }) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Center(
              child: Builder(
                builder: (innerContext) => ElevatedButton(
                  onPressed: () =>
                      PremiumStoreBottomSheet.show(context: innerContext),
                  child: const Text('Open Store'),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/premium',
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('Premium Screen')),
          ),
        ),
      ],
    );

    return MediaQuery(
      data: MediaQueryData(size: screenSize, disableAnimations: true),
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        useInheritedMediaQuery: true,
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) => BlocProvider<AuthBloc>.value(
          value: mockAuthBloc,
          child: MaterialApp.router(
            routerConfig: router,
            theme: theme ?? AppTheme.lightTheme,
          ),
        ),
      ),
    );
  }

  Future<void> openSheet(WidgetTester tester, {Size? size, ThemeData? theme}) async {
    tester.platformDispatcher.localeTestValue = const Locale('en', 'IN');
    addTearDown(() => tester.platformDispatcher.clearLocaleTestValue());

    final effectiveSize = size ?? const Size(390, 844);
    tester.view.physicalSize = effectiveSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      buildSheetHarness(screenSize: effectiveSize, theme: theme),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Store'));
    await tester.pumpAndSettle();
  }

  group('Visual Surface & Accessibility', () {
    testWidgets(
      'renders all packs cleanly at 320dp in light, dark, and midnight themes without overflow',
      (tester) async {
        for (final theme in [
          AppTheme.lightTheme,
          AppTheme.darkTheme,
          AppTheme.midnightTheme,
        ]) {
          await openSheet(
            tester,
            size: const Size(320, 640),
            theme: theme,
          );

          expect(tester.takeException(), isNull);
          expect(find.byType(PremiumStoreBottomSheet), findsOneWidget);
          expect(find.text('Stock up on supplies!'), findsOneWidget);
          expect(find.text('15,450'), findsOneWidget);
          expect(find.text('Starter Pack'), findsOneWidget);
          expect(find.text('Explorer Pack'), findsOneWidget);
          expect(find.text('Master Pack'), findsOneWidget);

          // Dismiss before next theme pass
          await tester.tap(find.byIcon(Icons.close_rounded));
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      'all money buttons (₹9, ₹19, ₹29) and BEST VALUE badge use pure Colors.white text with accessible contrast',
      (tester) async {
        await openSheet(tester);

        for (final priceLabel in ['₹9', '₹19', '₹29']) {
          final textFinder = find.text(priceLabel);
          expect(textFinder, findsOneWidget);

          final Text textWidget = tester.widget<Text>(textFinder);
          expect(
            textWidget.style?.color,
            equals(Colors.white),
            reason: '$priceLabel button text must be pure white',
          );

          final pillFinder = find.ancestor(
            of: textFinder,
            matching: find.byType(Container),
          );
          Container? matchedPill;
          for (final element in pillFinder.evaluate()) {
            final widget = element.widget as Container;
            final decoration = widget.decoration;
            if (decoration is BoxDecoration && decoration.color != null) {
              matchedPill = widget;
              break;
            }
          }
          expect(matchedPill, isNotNull);
          final bg = (matchedPill!.decoration as BoxDecoration).color!;
          expect(
            contrastRatioWithWhite(bg),
            greaterThanOrEqualTo(4.5),
            reason: '$priceLabel background must meet 4.5:1 contrast for white text',
          );
        }

        final badgeFinder = find.text('BEST VALUE');
        await tester.ensureVisible(badgeFinder);
        await tester.pumpAndSettle();
        final badgeText = tester.widget<Text>(badgeFinder);
        expect(badgeText.style?.color, equals(Colors.white));
        expect(badgeText.style?.shadows, isNull);
      },
    );

    testWidgets(
      'shows Pro Membership Active status card for Pro users instead of upsell',
      (tester) async {
        final proUser = baseUser.copyWith(
          isPremium: true,
          premiumExpiryDate: DateTime.now().add(const Duration(days: 30)),
        );
        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(proUser));
        when(
          () => mockAuthBloc.stream,
        ).thenAnswer((_) => Stream.value(AuthState.authenticated(proUser)));

        await openSheet(tester);

        expect(find.text('Pro Membership Active'), findsOneWidget);
        expect(find.text('VOWL PREMIUM'), findsNothing);
      },
    );
  });

  group('Checkout & Coin Verification Flow', () {
    testWidgets(
      'shows in-sheet Failure Overlay when offline and Retry triggers checkout once back online',
      (tester) async {
        when(
          () => mockInternetConnection.hasInternetAccess,
        ).thenAnswer((_) async => false);

        await openSheet(tester);

        await tester.ensureVisible(find.text('Starter Pack'));
        await tester.tap(find.text('Starter Pack'));
        await tester.pumpAndSettle();

        verifyNever(() => mockPaymentService.createOrder(packId: any(named: 'packId')));
        expect(find.text('PURCHASE FAILED'), findsOneWidget);
        expect(
          find.text(
            'No internet connection. Please check your network and try again.',
          ),
          findsOneWidget,
        );
        expect(find.text('RETRY'), findsOneWidget);

        // Restore connectivity and tap RETRY
        when(
          () => mockInternetConnection.hasInternetAccess,
        ).thenAnswer((_) async => true);
        when(
          () => mockPaymentService.createOrder(packId: 'starter_pack'),
        ).thenAnswer(
          (_) async => {
            'orderId': 'order_retry_1',
            'amount': 900,
            'currency': 'INR',
          },
        );
        when(
          () => mockPaymentService.openCheckout(
            amount: 9.0,
            contact: '+919876543210',
            email: baseUser.email,
            orderId: 'order_retry_1',
            currency: 'INR',
            description: 'Vowl Store - Starter Pack',
          ),
        ).thenReturn(true);

        await tester.tap(find.text('RETRY'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        verify(() => mockPaymentService.createOrder(packId: 'starter_pack')).called(1);
        expect(find.text('Processing Payment...'), findsOneWidget);

        // Cancel cleanly to clear active 2-minute timeout timer
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'verifies coin purchase, reloads user, plays tally audio, shows Success Overlay, and closes on Continue',
      (tester) async {
        when(
          () => mockPaymentService.createOrder(packId: 'starter_pack'),
        ).thenAnswer(
          (_) async => {
            'orderId': 'order_store_123',
            'amount': 900,
            'currency': 'INR',
          },
        );
        when(
          () => mockPaymentService.openCheckout(
            amount: 9.0,
            contact: '+919876543210',
            email: baseUser.email,
            orderId: 'order_store_123',
            currency: 'INR',
            description: 'Vowl Store - Starter Pack',
          ),
        ).thenReturn(true);
        when(
          () => mockPaymentService.verifyCoinPurchase(
            orderId: 'order_store_123',
            paymentId: 'pay_store_123',
            signature: 'sig_store_123',
            coins: 500,
            keys: 0,
            packId: 'starter_pack',
          ),
        ).thenAnswer((_) async {});

        await openSheet(tester);

        await tester.ensureVisible(find.text('Starter Pack'));
        await tester.tap(find.text('Starter Pack'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Processing Payment...'), findsOneWidget);
        expect(capturedOnSuccess, isNotNull);

        capturedOnSuccess!(
          PaymentSuccessResponse(
            'pay_store_123',
            'order_store_123',
            'sig_store_123',
            {},
          ),
        );
        await tester.pumpAndSettle();

        verify(
          () => mockPaymentService.verifyCoinPurchase(
            orderId: 'order_store_123',
            paymentId: 'pay_store_123',
            signature: 'sig_store_123',
            coins: 500,
            keys: 0,
            packId: 'starter_pack',
          ),
        ).called(1);
        verify(() => mockAuthBloc.add(const AuthReloadUser())).called(1);
        verify(() => mockSoundService.playCoinTally(count: 8)).called(1);

        expect(
          find.text('Purchase successful! Enjoy your items.'),
          findsOneWidget,
        );
        expect(find.text('+500 Coins'), findsOneWidget);
        expect(find.text('Transaction ID'), findsOneWidget);
        expect(find.text('pay_store_123'), findsOneWidget);

        final continueText = tester.widget<Text>(find.text('Continue'));
        expect(continueText.style?.color, equals(Colors.white));

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.byType(PremiumStoreBottomSheet), findsNothing);
      },
    );

    testWidgets(
      'shows verifying notice without RETRY button when bank succeeded but verification remained unconfirmed',
      (tester) async {
        when(
          () => mockPaymentService.createOrder(packId: 'explorer_pack'),
        ).thenAnswer(
          (_) async => {
            'orderId': 'order_exp_999',
            'amount': 1900,
            'currency': 'INR',
          },
        );
        when(
          () => mockPaymentService.openCheckout(
            amount: 19.0,
            contact: '+919876543210',
            email: baseUser.email,
            orderId: 'order_exp_999',
            currency: 'INR',
            description: 'Vowl Store - Explorer Pack',
          ),
        ).thenReturn(true);
        when(
          () => mockPaymentService.verifyCoinPurchase(
            orderId: any(named: 'orderId'),
            paymentId: any(named: 'paymentId'),
            signature: any(named: 'signature'),
            coins: any(named: 'coins'),
            keys: any(named: 'keys'),
            packId: any(named: 'packId'),
          ),
        ).thenThrow(Exception('Transient timeout'));

        await openSheet(tester);

        await tester.ensureVisible(find.text('Explorer Pack'));
        await tester.tap(find.text('Explorer Pack'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        capturedOnSuccess!(
          PaymentSuccessResponse(
            'pay_pending_999',
            'order_exp_999',
            'sig_exp_999',
            {},
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1300));
        await tester.pump(const Duration(milliseconds: 1600));
        await tester.pumpAndSettle();

        verify(
          () => mockPaymentService.createOrder(packId: 'explorer_pack'),
        ).called(1);
        verify(
          () => mockPaymentService.verifyCoinPurchase(
            orderId: 'order_exp_999',
            paymentId: 'pay_pending_999',
            signature: 'sig_exp_999',
            coins: 1200,
            keys: 2,
            packId: 'explorer_pack',
          ),
        ).called(2);

        expect(find.textContaining('pay_pending_999'), findsWidgets);
        expect(find.text('RETRY'), findsNothing);
        expect(find.text('Close'), findsOneWidget);

        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'handles Razorpay payment failure cleanly with Failure Overlay',
      (tester) async {
        when(
          () => mockPaymentService.createOrder(packId: 'master_pack'),
        ).thenAnswer(
          (_) async => {
            'orderId': 'order_master_fail',
            'amount': 2900,
            'currency': 'INR',
          },
        );
        when(
          () => mockPaymentService.openCheckout(
            amount: 29.0,
            contact: '+919876543210',
            email: baseUser.email,
            orderId: 'order_master_fail',
            currency: 'INR',
            description: 'Vowl Store - Master Pack',
          ),
        ).thenReturn(true);

        await openSheet(tester);

        await tester.ensureVisible(find.text('Master Pack'));
        await tester.tap(find.text('Master Pack'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        capturedOnFailure!(
          PaymentFailureResponse(
            Razorpay.NETWORK_ERROR,
            'Payment declined by bank',
            null,
          ),
        );
        await tester.pumpAndSettle();

        verify(
          () => mockPaymentService.createOrder(packId: 'master_pack'),
        ).called(1);
        expect(find.text('PURCHASE FAILED'), findsOneWidget);
        expect(find.text('Payment declined by bank'), findsOneWidget);
        expect(find.text('RETRY'), findsOneWidget);
      },
    );

    testWidgets(
      'dismisses processing cleanly without error overlay when Razorpay payment is cancelled',
      (tester) async {
        when(
          () => mockPaymentService.createOrder(packId: 'starter_pack'),
        ).thenAnswer(
          (_) async => {
            'orderId': 'order_cancel_1',
            'amount': 900,
            'currency': 'INR',
          },
        );
        when(
          () => mockPaymentService.openCheckout(
            amount: 9.0,
            contact: '+919876543210',
            email: baseUser.email,
            orderId: 'order_cancel_1',
            currency: 'INR',
            description: 'Vowl Store - Starter Pack',
          ),
        ).thenReturn(true);

        await openSheet(tester);

        await tester.ensureVisible(find.text('Starter Pack'));
        await tester.tap(find.text('Starter Pack'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Processing Payment...'), findsOneWidget);

        capturedOnFailure!(
          PaymentFailureResponse(
            Razorpay.PAYMENT_CANCELLED,
            'Payment cancelled by user',
            null,
          ),
        );
        await tester.pumpAndSettle();

        verify(() => mockHapticService.light()).called(1);
        expect(find.text('Processing Payment...'), findsNothing);
        expect(find.text('PURCHASE FAILED'), findsNothing);
      },
    );

    testWidgets(
      'uses workspace_premium_rounded and shieldCheck icons with zero crown icons for free and VIP users',
      (tester) async {
        // Free user state -> VOWL PREMIUM upsell card
        await openSheet(tester);
        expect(find.byIcon(LucideIcons.crown), findsNothing);
        expect(find.byIcon(Icons.workspace_premium_rounded), findsOneWidget);

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        // Active VIP user state -> Pro Membership Active banner
        final vipUser = UserEntity(
          id: baseUser.id,
          email: baseUser.email,
          displayName: baseUser.displayName,
          coins: baseUser.coins,
          hintCount: baseUser.hintCount,
          isPremium: true,
          premiumExpiryDate: DateTime.now().add(const Duration(days: 30)),
        );
        when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(vipUser));
        when(
          () => mockAuthBloc.stream,
        ).thenAnswer((_) => Stream.value(AuthState.authenticated(vipUser)));

        await tester.tap(find.text('Open Store'));
        await tester.pumpAndSettle();

        expect(find.byIcon(LucideIcons.crown), findsNothing);
        expect(find.byIcon(LucideIcons.shieldCheck), findsOneWidget);
      },
    );
  });
}
