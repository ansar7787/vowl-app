import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/pages/offline_quota_actions.dart';
import 'package:vowl/core/presentation/pages/offline_quota_exhausted_page.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

class _MockAdService extends Mock implements AdService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockAdService mockAdService;

  setUp(() async {
    mockAdService = _MockAdService();
    when(() => mockAdService.isRewardedAdLoaded).thenReturn(true);

    await di.sl.reset();
    di.sl.registerSingleton<AdService>(mockAdService);
    di.sl.registerSingleton<LocaleService>(LocaleService());
  });

  tearDown(() async {
    await di.sl.reset();
  });

  Widget buildApp({
    required Future<void> Function() onRetry,
    required VoidCallback onAdWatched,
    required VoidCallback onClose,
    Size size = const Size(390, 844),
    ThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: '/quota',
      routes: [
        GoRoute(
          path: '/quota',
          builder: (_, _) => OfflineQuotaExhaustedPage(
            onRetry: onRetry,
            onAdWatched: onAdWatched,
            onClose: onClose,
          ),
        ),
        GoRoute(
          path: AppRouter.premiumRoute,
          builder: (_, _) => const Scaffold(body: Text('PREMIUM_ROUTE')),
        ),
      ],
    );

    return Directionality(
      textDirection: direction,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp.router(
          theme: theme ?? AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
  }

  group('OfflineQuotaExhaustedPage', () {
    testWidgets('renders Clean-White Swiss Bento gate actions and invokes retry/close callbacks', (tester) async {
      var retried = false;
      var closed = false;

      await tester.pumpWidget(
        buildApp(
          onRetry: () async => retried = true,
          onAdWatched: () {},
          onClose: () => closed = true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OfflineQuotaActions), findsOneWidget);
      expect(find.text('Offline Limit Reached'), findsOneWidget);
      expect(find.text('Reconnect'), findsOneWidget);
      expect(find.text('Watch Ad for +3 Levels'), findsOneWidget);
      expect(find.text('Unlock Unlimited Offline'), findsOneWidget);

      await tester.tap(find.text('Reconnect'));
      await tester.pumpAndSettle();
      expect(retried, isTrue);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(closed, isTrue);
    });

    testWidgets('survives 320x568 at 2.0x text scale, RTL, Dark and Midnight without overflow', (tester) async {
      await tester.pumpWidget(
        buildApp(
          onRetry: () async {},
          onAdWatched: () {},
          onClose: () {},
          size: const Size(320, 568),
          theme: AppTheme.darkTheme,
          direction: TextDirection.rtl,
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        buildApp(
          onRetry: () async {},
          onAdWatched: () {},
          onClose: () {},
          theme: AppTheme.midnightTheme,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
