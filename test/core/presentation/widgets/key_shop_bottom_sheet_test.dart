import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/error/failures.dart';
import 'package:vowl/core/presentation/widgets/key_shop_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/modern_game_dialog.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/domain/usecases/purchase_golden_key.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockHapticService extends Mock implements HapticService {}

class MockLocaleService extends Mock implements LocaleService {}

class MockPurchaseGoldenKey extends Mock implements PurchaseGoldenKey {}

class MockSoundService extends Mock implements SoundService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockHapticService mockHapticService;
  late MockLocaleService mockLocaleService;
  late MockPurchaseGoldenKey mockPurchaseGoldenKey;
  late MockSoundService mockSoundService;

  setUpAll(() {
    registerFallbackValue(const AuthReloadUser());
    registerFallbackValue(const PurchaseGoldenKeyParams(cost: 150));
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({'claims_keys': 0});

    mockAuthBloc = MockAuthBloc();
    mockHapticService = MockHapticService();
    mockLocaleService = MockLocaleService();
    mockPurchaseGoldenKey = MockPurchaseGoldenKey();
    mockSoundService = MockSoundService();

    when(() => mockHapticService.selection()).thenAnswer((_) async {});
    when(() => mockHapticService.light()).thenAnswer((_) async {});
    when(() => mockHapticService.success()).thenAnswer((_) async {});
    when(() => mockHapticService.error()).thenAnswer((_) async {});
    when(() => mockSoundService.playCoinSparkle()).thenAnswer((_) async {});

    when(
      () => mockLocaleService.tr(
        any(),
        args: any(named: 'args'),
        fallback: any(named: 'fallback'),
      ),
    ).thenAnswer((inv) {
      final key = inv.positionalArguments[0] as String;
      final args = (inv.namedArguments[#args] as List<String>?) ?? [];
      final fallback = inv.namedArguments[#fallback] as String?;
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
    await registerSingleton<PurchaseGoldenKey>(mockPurchaseGoldenKey);
    await registerSingleton<SoundService>(mockSoundService);
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<PurchaseGoldenKey>()) {
      await di.sl.unregister<PurchaseGoldenKey>();
    }
    if (di.sl.isRegistered<SoundService>()) {
      await di.sl.unregister<SoundService>();
    }
    if (di.sl.isRegistered<HapticService>()) {
      await di.sl.unregister<HapticService>();
    }
    if (di.sl.isRegistered<LocaleService>()) {
      await di.sl.unregister<LocaleService>();
    }
  });

  double contrastRatioWithWhite(Color bg) => 1.05 / (bg.computeLuminance() + 0.05);

  Future<void> openKeyShop(
    WidgetTester tester, {
    required UserEntity user,
    ThemeData? theme,
    Size screenSize = const Size(390, 844),
  }) async {
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(user));
    when(
      () => mockAuthBloc.stream,
    ).thenAnswer((_) => Stream.value(AuthState.authenticated(user)));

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
                      KeyShopBottomSheet.show(context: innerContext),
                  child: const Text('Open Key Shop'),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/premium',
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('Premium')),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      MediaQuery(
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
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Key Shop'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'renders cleanly across themes with live balances and WCAG-compliant white CTA text',
    (tester) async {
      final richUser = UserEntity(
        id: 'key_user_1',
        email: 'keys@vowl.app',
        displayName: 'Key Collector',
        coins: 450,
        keys: 3,
      );

      for (final theme in [
        AppTheme.lightTheme,
        AppTheme.darkTheme,
        AppTheme.midnightTheme,
      ]) {
        await openKeyShop(
          tester,
          user: richUser,
          theme: theme,
          screenSize: const Size(320, 640),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Golden Key'), findsOneWidget);
        expect(find.text('450'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('150 Coins'), findsOneWidget);

        final ctaText = tester.widget<Text>(find.text('150 Coins'));
        expect(ctaText.style?.color, equals(Colors.white));

        final pillFinder = find.ancestor(
          of: find.text('150 Coins'),
          matching: find.byType(Container),
        );
        Container? ctaContainer;
        for (final element in pillFinder.evaluate()) {
          final w = element.widget as Container;
          final d = w.decoration;
          if (d is BoxDecoration && d.color != null) {
            ctaContainer = w;
            break;
          }
        }
        expect(ctaContainer, isNotNull);
        final bg = (ctaContainer!.decoration as BoxDecoration).color!;
        expect(contrastRatioWithWhite(bg), greaterThanOrEqualTo(4.5));

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'purchases key with coins, dispatches AuthReloadUser, plays sparkle, and shows confirmation',
    (tester) async {
      final user = UserEntity(
        id: 'key_user_2',
        email: 'buyer@vowl.app',
        displayName: 'Key Buyer',
        coins: 300,
        keys: 1,
      );
      when(
        () => mockPurchaseGoldenKey.call(any()),
      ).thenAnswer((_) async => const Right(null));

      await openKeyShop(tester, user: user);

      await tester.tap(find.text('150 Coins'));
      await tester.pumpAndSettle();

      verify(
        () => mockPurchaseGoldenKey.call(
          const PurchaseGoldenKeyParams(cost: 150),
        ),
      ).called(1);
      verify(() => mockAuthBloc.add(const AuthReloadUser())).called(1);
      verify(() => mockHapticService.success()).called(1);
      verify(() => mockSoundService.playCoinSparkle()).called(1);
      expect(find.byType(ModernGameDialog), findsOneWidget);
      expect(find.text('GOT A KEY!'), findsOneWidget);

      await tester.tap(find.text('AWESOME'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'shows error dialog cleanly when backend purchase fails without locking sheet',
    (tester) async {
      final user = UserEntity(
        id: 'key_user_3',
        email: 'fail@vowl.app',
        displayName: 'Key Fail',
        coins: 300,
        keys: 1,
      );
      when(
        () => mockPurchaseGoldenKey.call(any()),
      ).thenAnswer((_) async => const Left(ServerFailure('Backend error')));

      await openKeyShop(tester, user: user);

      await tester.tap(find.text('150 Coins'));
      await tester.pumpAndSettle();

      verify(() => mockHapticService.error()).called(1);
      expect(find.text('PURCHASE FAILED'), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Golden Key'), findsOneWidget);
    },
  );

  testWidgets('shows not enough coins dialog when userCoins < 150', (
    tester,
  ) async {
    final poorUser = UserEntity(
      id: 'key_user_4',
      email: 'poor@vowl.app',
      displayName: 'Poor Explorer',
      coins: 40,
      keys: 0,
    );

    await openKeyShop(tester, user: poorUser);

    await tester.tap(find.text('150 Coins'));
    await tester.pumpAndSettle();

    verifyNever(() => mockPurchaseGoldenKey.call(any()));
    expect(find.text('NOT ENOUGH COINS'), findsOneWidget);

    await tester.tap(find.text('KEEP PLAYING'));
    await tester.pumpAndSettle();
  });
}
