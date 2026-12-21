import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/notification_permission_sheet.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/notification_permission_helper.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/home/presentation/widgets/home_action_banner_card.dart';
import 'package:vowl/features/home/presentation/widgets/home_compact_reward_banner.dart';
import 'package:vowl/features/home/presentation/widgets/home_priority_banner.dart';
import 'package:vowl/features/home/presentation/widgets/weekly_league_reward_home_card.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';

class MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState>
    implements EconomyBloc {}

class MockHapticService extends Mock implements HapticService {}

class MockLocaleService extends Mock implements LocaleService {}

class _FakeEconomyEvent extends Fake implements EconomyEvent {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockEconomyBloc mockEconomyBloc;
  late MockHapticService mockHaptic;
  late MockLocaleService mockLocale;
  late List<String> navigatedRoutes;

  setUpAll(() {
    registerFallbackValue(_FakeEconomyEvent());
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    NotificationPermissionHelper.testStatusOverride = null;
    NotificationPermissionHelper.testRequestOverride = null;
    NotificationPermissionHelper.testOpenSettingsOverride = null;
    VowlMotion.lowAnimationModeOverride.value = true;
    navigatedRoutes = [];
    mockEconomyBloc = MockEconomyBloc();
    mockHaptic = MockHapticService();
    mockLocale = MockLocaleService();

    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer((inv) {
      final fallback = inv.namedArguments[#fallback] as String?;
      final key = inv.positionalArguments.first as String;
      final args = inv.namedArguments[#args] as List<String>?;
      var out = fallback ?? key;
      if (args != null) {
        for (int i = 0; i < args.length; i++) {
          out = out.replaceAll('{$i}', args[i]);
        }
        for (final arg in args) {
          out = out.replaceFirst('{}', arg);
        }
      }
      return out;
    });
    initLocaleServiceReference(mockLocale);

    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());

    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    di.sl.registerSingleton<HapticService>(mockHaptic);
  });

  tearDown(() {
    NotificationPermissionHelper.testStatusOverride = null;
    NotificationPermissionHelper.testRequestOverride = null;
    NotificationPermissionHelper.testOpenSettingsOverride = null;
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
  });

  Widget wrap({
    required UserEntity user,
    String? streakProtectionMessage,
    bool isOffline = false,
    void Function({required Offset originOffset, required int coins})?
    onClaimedCoins,
    ThemeData? theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
    TextDirection direction = TextDirection.ltr,
  }) {
    final router = GoRouter(
      initialLocation: '/test',
      routes: [
        GoRoute(
          path: '/test',
          builder: (_, _) => Scaffold(
            body: Center(
              child: HomePriorityBanner(
                user: user,
                streakProtectionMessage: streakProtectionMessage,
                isOffline: isOffline,
                onClaimedCoins: onClaimedCoins,
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.streakRoute,
          builder: (_, _) {
            navigatedRoutes.add(AppRouter.streakRoute);
            return const Scaffold(body: Text('Streak'));
          },
        ),
        GoRoute(
          path: AppRouter.gamesRoute,
          builder: (_, _) {
            navigatedRoutes.add(AppRouter.gamesRoute);
            return const Scaffold(body: Text('Games'));
          },
        ),
      ],
    );

    return BlocProvider<EconomyBloc>.value(
      value: mockEconomyBloc,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Directionality(
          textDirection: direction,
          child: MaterialApp.router(
            key: UniqueKey(),
            theme: theme ?? AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      ),
    );
  }

  testWidgets('prioritizes unclaimed Weekly League Reward over streak and offline tiers with white CTA across all modes', (
    tester,
  ) async {
    final winner = UserEntity(
      id: 'u_win',
      email: 'win@vowl.app',
      previousRank: 1,
      previousRankWeekKey: WeeklyLeagueRewardHelper.getPreviousWeekKey(),
      currentStreak: 0,
      previousStreak: 9,
      isPremium: true,
    );

    await tester.pumpWidget(
      wrap(
        user: winner,
        streakProtectionMessage: 'progression.streak_shield_activated',
        isOffline: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(WeeklyLeagueRewardHomeCard), findsOneWidget);
    expect(find.text('#1 WEEKLY PRIZE'), findsOneWidget);
    expect(find.text('500'), findsOneWidget);
    expect(find.text('+500'), findsNothing);
    expect(find.text('7d VIP'), findsOneWidget);
    expect(find.byIcon(Icons.workspace_premium_rounded), findsOneWidget);
    expect(find.text('Streak Shield Protected You'), findsNothing);
    expect(find.text('Offline Ready Mode'), findsNothing);
    final lightBtn = tester.widget<VowlBentoButton>(find.byType(VowlBentoButton));
    expect(lightBtn.foregroundColor, Colors.white);
    expect(lightBtn.backgroundColor, AppColors.amber600);
    expect(lightBtn.minHeight, 36);

    // Midnight + 320x568 2.0x RTL: clean single-line copy + matching Gold amber600 CTA & white text
    await tester.pumpWidget(
      wrap(
        user: winner,
        theme: AppTheme.midnightTheme,
        size: const Size(320, 568),
        textScale: 2.0,
        direction: TextDirection.rtl,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final midnightBtn = tester.widget<VowlBentoButton>(find.byType(VowlBentoButton));
    expect(midnightBtn.foregroundColor, Colors.white);
    expect(midnightBtn.backgroundColor, AppColors.amber400);
    expect(midnightBtn.expandWidth, isTrue);

    // Claimed receipt state shows clean Emerald Claimed pill instead of active CTA.
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(375, 812)),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: HomeCompactRewardBanner(
              badgeIcon: Icons.emoji_events_rounded,
              badgeColor: AppColors.amber600,
              heading: '#1 PRIZE CLAIMED',
              headingColor: AppColors.amber600,
              coins: 500,
              secondaryLabel: '7d VIP',
              ctaLabel: 'Claim',
              claimedLabel: 'Claimed',
              isClaimed: true,
              onClaim: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('#1 PRIZE CLAIMED'), findsOneWidget);
    final claimedText = tester.widget<Text>(find.text('Claimed'));
    expect(claimedText.style?.color, Colors.white);
    expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));
    expect(find.byType(VowlBentoButton), findsNothing);
  });

  testWidgets(
    'shows Streak Shield with exact remaining count, then honest Restore Streak states, and skips fake restore when previousStreak is 0',
    (tester) async {
      const shieldedUser = UserEntity(
        id: 'u_shield',
        email: 'shield@vowl.app',
        currentStreak: 6,
        streakFreezes: 1,
      );

      await tester.pumpWidget(
        wrap(
          user: shieldedUser,
          streakProtectionMessage: 'progression.streak_shield_activated',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Streak Shield Protected You'), findsOneWidget);
      expect(find.text('6d streak kept safe · 1 shield left'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Streak Shield Protected You'), findsNothing);

      // No lost streak to restore when previousStreak == 0 — never fake a 1-day restore banner.
      const zeroPrevUser = UserEntity(
        id: 'u_zero_prev',
        email: 'zero@vowl.app',
        currentStreak: 0,
        previousStreak: 0,
      );
      await tester.pumpWidget(
        wrap(
          user: zeroPrevUser,
          streakProtectionMessage: 'progression.streak_lost_reset',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HomeActionBannerCard), findsNothing);

      // Broken 7-day streak with insufficient coins shows red 107/300 & free Day 1 option on 1 line.
      const lowCoinLostUser = UserEntity(
        id: 'u_lost_low',
        email: 'lost@vowl.app',
        currentStreak: 0,
        previousStreak: 7,
        coins: 107,
      );
      await tester.pumpWidget(wrap(size: const Size(360, 800), user: lowCoinLostUser));
      await tester.pumpAndSettle();

      expect(find.text('Restore 7-Day Streak'), findsOneWidget);
      expect(find.byType(VowlCoinIcon), findsOneWidget);
      final lowLine = find.text('Vault: \uFFFC107/300 or Day 1 free', findRichText: true);
      expect(lowLine, findsOneWidget);
      expect(tester.getRect(lowLine).height, lessThan(22.0));
      TextSpan? lowRatioSpan;
      tester.widget<RichText>(lowLine).text.visitChildren((span) {
        if (span is TextSpan && span.text == '107/300') lowRatioSpan = span;
        return true;
      });
      expect(lowRatioSpan?.style?.color, AppColors.rose700);
      expect(find.text('Open Streak Vault'), findsOneWidget);

      // With >= 300 coins, shows green 450/300 & 8d outcome on 1 line.
      const fundedLostUser = UserEntity(
        id: 'u_lost_funded',
        email: 'funded@vowl.app',
        currentStreak: 0,
        previousStreak: 7,
        coins: 450,
      );
      await tester.pumpWidget(
        wrap(
          size: const Size(360, 800),
          user: fundedLostUser,
          theme: AppTheme.midnightTheme,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Restore 7-Day Streak'), findsOneWidget);
      expect(find.byType(VowlCoinIcon), findsOneWidget);
      final fundedLine = find.text(
        'Vault: \uFFFC450/300 to restore 8d',
        findRichText: true,
      );
      expect(fundedLine, findsOneWidget);
      expect(tester.getRect(fundedLine).height, lessThan(22.0));
      TextSpan? fundedRatioSpan;
      tester.widget<RichText>(fundedLine).text.visitChildren((span) {
        if (span is TextSpan && span.text == '450/300') fundedRatioSpan = span;
        return true;
      });
      expect(fundedRatioSpan?.style?.color, AppColors.emerald400);
      final card = tester.widget<VowlBentoCard>(find.byType(VowlBentoCard));
      expect(card.backgroundColor, AppColorTokens.midnight.surface);
      expect(card.borderColor, AppColorTokens.midnight.border);
      final repairBtn = tester.widget<VowlBentoButton>(find.byType(VowlBentoButton));
      expect(repairBtn.foregroundColor, Colors.white);
      expect(repairBtn.backgroundColor, AppColors.indigo500);

      await tester.tap(find.text('Repair · 300'));
      await tester.pumpAndSettle();
      expect(navigatedRoutes, contains(AppRouter.streakRoute));
    },
  );

  testWidgets('prioritizes VIP Daily Gift (+100 Coins) over Offline Ready and spawns coin burst only on claim success', (
    tester,
  ) async {
    final claimedCoins = <int>[];
    final ecoController = StreamController<EconomyState>.broadcast();
    whenListen(
      mockEconomyBloc,
      ecoController.stream,
      initialState: const EconomyState(),
    );

    final vipUser = UserEntity(
      id: 'u_vip',
      email: 'vip@vowl.app',
      isPremium: true,
      lastVipGiftDate: DateTime(2020, 1, 1),
    );

    await tester.pumpWidget(
      wrap(
        user: vipUser,
        isOffline: true,
        onClaimedCoins: ({required originOffset, required coins}) {
          expect(originOffset.dx, greaterThan(0));
          expect(originOffset.dy, greaterThan(0));
          claimedCoins.add(coins);
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('VIP MEMBER BONUS'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
    expect(find.text('Daily Gift'), findsOneWidget);
    expect(find.byType(VowlCoinIcon), findsOneWidget);
    expect(find.text('Offline Ready Mode'), findsNothing);
    final vipClaimBtn = tester.widget<VowlBentoButton>(find.byType(VowlBentoButton));
    expect(vipClaimBtn.minHeight, 36);
    expect(vipClaimBtn.foregroundColor, Colors.white);

    // Offline/error fails cleanly without triggering coin burst.
    await tester.tap(find.text('Claim'));
    await tester.pump();
    ecoController.add(const EconomyState(isLoading: true));
    await tester.pump();
    ecoController.add(const EconomyState(isLoading: false, message: 'error.network'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(claimedCoins, isEmpty);

    // Successful claim triggers 100-coin flight burst once.
    await tester.tap(find.text('Claim'));
    await tester.pump();
    ecoController.add(const EconomyState(isLoading: true));
    await tester.pump();
    ecoController.add(const EconomyState(isLoading: false));
    await tester.pumpAndSettle();
    verify(
      () => mockEconomyBloc.add(const EconomyClaimVipGiftRequested()),
    ).called(2);
    expect(claimedCoins, [100]);
    await ecoController.close();
  });

  testWidgets(
    'shows Offline Ready Mode cleanly on 320x568 2.0x RTL dark without ellipsis or overflow',
    (tester) async {
      const regularUser = UserEntity(id: 'u_reg', email: 'reg@vowl.app');
      await tester.pumpWidget(wrap(user: regularUser, isOffline: false));
      await tester.pumpAndSettle();

      expect(find.byType(HomeActionBannerCard), findsNothing);
      expect(find.textContaining('notification'), findsNothing);
      expect(find.textContaining('reminder'), findsNothing);

      await tester.pumpWidget(
        wrap(
          user: regularUser,
          isOffline: true,
          theme: AppTheme.darkTheme,
          size: const Size(320, 568),
          textScale: 2.0,
          direction: TextDirection.rtl,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Offline Ready Mode'), findsOneWidget);
      expect(find.byType(FittedBox), findsNothing);
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(text.overflow, isNot(TextOverflow.ellipsis));
      }
    },
  );

  testWidgets('resets dismissed banner state when user.id switches across accounts', (
    tester,
  ) async {
    const accountA = UserEntity(
      id: 'u_banner_a',
      email: 'a@vowl.app',
      currentStreak: 0,
      previousStreak: 5,
    );
    const accountB = UserEntity(
      id: 'u_banner_b',
      email: 'b@vowl.app',
      currentStreak: 0,
      previousStreak: 3,
    );

    await tester.pumpWidget(wrap(user: accountA));
    await tester.pumpAndSettle();
    expect(find.text('Restore 5-Day Streak'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Restore 5-Day Streak'), findsNothing);

    await tester.pumpWidget(wrap(user: accountB));
    await tester.pumpAndSettle();
    expect(find.text('Restore 3-Day Streak'), findsOneWidget);
  });

  testWidgets('shows tier-5 Enable Smart Reminders banner when OS permission denied and triggers OS prompt or Settings sheet', (
    tester,
  ) async {
    const idleUser = UserEntity(id: 'u_notif', email: 'notif@vowl.app', currentStreak: 2);
    var osStatus = NotificationOsStatus.denied;
    NotificationPermissionHelper.testStatusOverride = () async => osStatus;
    var requested = false;
    var settingsOpened = false;
    NotificationPermissionHelper.testRequestOverride = () async {
      requested = true;
      osStatus = NotificationOsStatus.granted;
      return true;
    };
    NotificationPermissionHelper.testOpenSettingsOverride = () async {
      settingsOpened = true;
      return true;
    };

    await tester.pumpWidget(wrap(user: idleUser));
    await tester.pumpAndSettle();

    expect(find.text('Enable Smart Reminders'), findsOneWidget);
    expect(find.text('Allow'), findsOneWidget);
    expect(find.text('9 AM words, 8:30 PM streak & Sunday League alerts'), findsOneWidget);

    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(requested, isTrue);
    expect(find.text('Enable Smart Reminders'), findsNothing);

    // Pair cards render at identical height on 390px phone and never auto-show banner when permanentlyDenied or dismissed twice
    NotificationPermissionHelper.testStatusOverride = () async => NotificationOsStatus.permanentlyDenied;
    expect(await NotificationPermissionHelper.shouldShowHomeBanner(), isFalse);

    NotificationPermissionHelper.testStatusOverride = () async => NotificationOsStatus.denied;
    await NotificationPermissionHelper.recordDismissed();
    expect(await NotificationPermissionHelper.shouldShowHomeBanner(), isFalse);
    await NotificationPermissionHelper.recordDismissed();
    // Even after simulated 15d elapsed, 2nd dismissal permanently stops Home banner nagging
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      'notif_prompt_dismissed_at_ms',
      DateTime.now().subtract(const Duration(days: 15)).millisecondsSinceEpoch,
    );
    expect(await NotificationPermissionHelper.shouldShowHomeBanner(), isFalse);

    // Soft-primer sheet pair cards render visually consistent heights with real copy
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(390, 844)),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: TextButton(
                onPressed: () => NotificationPermissionSheet.show(ctx),
                child: const Text('OPEN_STANDARD_PRIMER'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('OPEN_STANDARD_PRIMER'));
    await tester.pumpAndSettle();
    expect(find.text('Daily & Streak'), findsOneWidget);
    expect(find.text('Weekly League'), findsOneWidget);
    expect(find.text('9 AM word drops & 8:30 PM streak save'), findsOneWidget);
    expect(find.text('Sunday 8 PM reset & rank challenges'), findsOneWidget);

    final pairCards = tester.widgetList<VowlBentoCard>(find.descendant(
      of: find.byType(NotificationPermissionSheet),
      matching: find.byType(VowlBentoCard),
    ));
    expect(pairCards.length, 2);
    final leftBox = tester.getSize(find.byWidget(pairCards.first));
    final rightBox = tester.getSize(find.byWidget(pairCards.last));
    expect(leftBox.height, rightBox.height);

    await tester.tap(find.text('Not Now'));
    await tester.pumpAndSettle();

    // Permanently-denied soft primer sheet opens Device Settings cleanly on 320x568
    await tester.pumpWidget(
      MediaQuery(
        key: UniqueKey(),
        data: const MediaQueryData(size: Size(320, 568)),
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: TextButton(
                onPressed: () => NotificationPermissionSheet.show(ctx, isPermanentlyDenied: true),
                child: const Text('OPEN_PRIMER'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('OPEN_PRIMER'));
    await tester.pumpAndSettle();

    expect(find.text('Turn On Alerts in Device Settings'), findsOneWidget);
    expect(find.text('Open Device Settings'), findsOneWidget);
    await tester.tap(find.text('Open Device Settings'));
    await tester.pumpAndSettle();
    expect(settingsOpened, isTrue);
    expect(tester.takeException(), isNull);
  });
}
