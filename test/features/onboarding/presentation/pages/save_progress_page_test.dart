import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';
import 'package:vowl/features/onboarding/presentation/pages/save_progress_page.dart';
import 'package:vowl/features/onboarding/presentation/widgets/save_progress_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreAuthOnboardingCache.clear();
    await di.sl.reset();
    di.sl.registerSingleton<LocaleService>(LocaleService());
  });

  tearDown(() async {
    await PreAuthOnboardingCache.clear();
    await di.sl.reset();
  });

  Widget buildApp({
    Size size = const Size(390, 844),
    ThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.saveProgressRoute,
      routes: [
        GoRoute(
          path: AppRouter.saveProgressRoute,
          builder: (_, _) => const SaveProgressPage(),
        ),
        GoRoute(
          path: AppRouter.signupRoute,
          builder: (_, _) => const Scaffold(body: Text('SIGNUP_ROUTE')),
        ),
        GoRoute(
          path: AppRouter.loginRoute,
          builder: (_, _) => const Scaffold(body: Text('LOGIN_ROUTE')),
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

  group('SaveProgressPage', () {
    testWidgets(
      'displays hatched buddy at risk, vault summary, and routes Create Free Profile -> /signup',
      (tester) async {
        await PreAuthOnboardingCache.savePlacementResult(
          const PlacementResult(
            tier: SkillTier.advanced,
            score: 95,
            matchedMascotId: 'silver_wing',
            starterCoins: 100,
          ),
        );
        await PreAuthOnboardingCache.saveBuddyNickname('Pip');

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.byType(SaveProgressVaultCard), findsOneWidget);
        expect(find.text('PROGRESS UNSAVED ON DEVICE'), findsOneWidget);
        expect(find.text("Don't lose Pip & your progress"), findsOneWidget);
        expect(find.text('Pip'), findsOneWidget);
        expect(find.text('Unlocked companion'), findsOneWidget);
        expect(find.text('Saved on this device only'), findsOneWidget);
        expect(find.text('Advanced'), findsOneWidget);
        expect(find.text('100 Coins'), findsOneWidget);
        expect(find.text('Your Day-1 starting track'), findsOneWidget);
        expect(find.text('Free Cloud Backup'), findsOneWidget);
        expect(find.textContaining('+'), findsNothing);
        expect(find.textContaining('•'), findsNothing);
        expect(find.byType(VowlCoinIcon), findsOneWidget);

        final avatar = tester.widget<BuddyAvatar>(find.byType(BuddyAvatar));
        expect(avatar.emotion, 'worried');

        expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
        await tester.ensureVisible(find.text('Create Free Profile'));
        await tester.tap(find.text('Create Free Profile'));
        await tester.pumpAndSettle();

        expect(find.text('SIGNUP_ROUTE'), findsOneWidget);
      },
    );

    testWidgets('Log in link routes to /login and handles 320x568@2.0x Midnight RTL', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildApp(
          size: const Size(320, 568),
          theme: AppTheme.midnightTheme,
          direction: TextDirection.rtl,
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Log in'));
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(find.text('LOGIN_ROUTE'), findsOneWidget);
    });
  });
}
