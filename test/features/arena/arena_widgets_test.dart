import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/features/arena/domain/entities/arena_rank.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_matching_loader.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_quit_match_dialog.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_refuel_dialog.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_result_dialog.dart';

Widget _wrapWithScreenUtil(Widget child) {
  return ScreenUtilInit(
    designSize: const Size(390, 844),
    builder: (_, _) => MaterialApp(home: Scaffold(body: child)),
  );
}

void _expectNoGradients(WidgetTester tester) {
  final containers = tester.widgetList<Container>(find.byType(Container));
  for (final container in containers) {
    final decoration = container.decoration;
    if (decoration is BoxDecoration) {
      expect(
        decoration.gradient,
        isNull,
        reason: 'Arena cards/buttons must use solid colors with no gradients',
      );
    }
  }
}

void main() {
  group('Arena Widgets', () {
    testWidgets(
      'ArenaMatchingLoader renders animated blades and custom message',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithScreenUtil(
            const ArenaMatchingLoader(
              customMessage: 'Loading next vocabulary question...',
              showShareCode: false,
            ),
          ),
        );

        expect(find.text('Finding a match'), findsOneWidget);
        expect(
          find.text('Loading next vocabulary question...'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ArenaMatchingLoader shows room code, copy action, and optional Leave Room button',
      (tester) async {
        var canceled = false;
        await tester.pumpWidget(
          _wrapWithScreenUtil(
            ArenaMatchingLoader(
              roomCode: 'VOWL-TEST',
              showShareCode: true,
              onCancel: () => canceled = true,
            ),
          ),
        );

        expect(find.text('VOWL-TEST'), findsOneWidget);
        expect(find.text('Room code'), findsOneWidget);
        expect(find.byType(IconButton), findsNWidgets(2)); // Copy and Share
        expect(find.text('Leave Room'), findsOneWidget);
        await tester.tap(find.text('Leave Room'));
        expect(canceled, isTrue);
      },
    );

    testWidgets('ArenaQuitMatchDialog displays forfeit warning and actions', (
      tester,
    ) async {
      bool forfeited = false;

      await tester.pumpWidget(
        _wrapWithScreenUtil(
          ArenaQuitMatchDialog(
            onStay: () {},
            onForfeit: () {
              forfeited = true;
            },
          ),
        ),
      );

      expect(find.text('Forfeit Match?'), findsOneWidget);
      expect(find.textContaining('lose your 30 coins'), findsOneWidget);
      expect(find.text('Keep Playing'), findsOneWidget);
      expect(find.text('Forfeit (30 coins)'), findsOneWidget);

      await tester.ensureVisible(find.text('Forfeit (30 coins)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Forfeit (30 coins)'));
      expect(forfeited, true);
    });

    testWidgets(
      'ArenaRefuelDialog displays solid balance card, modern play icon, and no crowns or gradients',
      (tester) async {
        bool watchedAd = false;
        bool canceled = false;

        await tester.pumpWidget(
          _wrapWithScreenUtil(
            ArenaRefuelDialog(
              currentCoins: 12,
              requiredCoins: 30,
              onWatchAd: () {
                watchedAd = true;
              },
              onCancel: () {
                canceled = true;
              },
            ),
          ),
        );

        expect(find.text('Not Enough Coins'), findsOneWidget);
        expect(find.text('Your Balance'), findsOneWidget);
        expect(find.text('12 coins'), findsOneWidget);
        expect(find.text('Match Entry'), findsOneWidget);
        expect(find.text('30 coins'), findsOneWidget);
        expect(
          find.text('Watch a short video ad to get 30 coins and play.'),
          findsOneWidget,
        );
        expect(find.text('Watch Video Ad'), findsOneWidget);
        expect(find.text('+30 coins'), findsOneWidget);
        expect(find.text('Remove Ads with VIP'), findsOneWidget);
        expect(find.text('Instant refills'), findsOneWidget);
        expect(find.text('Not Now'), findsOneWidget);
        expect(
          find.byIcon(Icons.play_circle_filled_rounded),
          findsOneWidget,
        );
        expect(find.byIcon(LucideIcons.crown), findsNothing);
        expect(find.byIcon(LucideIcons.video), findsNothing);
        _expectNoGradients(tester);

        // Verify watch ad action
        await tester.tap(find.text('Watch Video Ad'));
        expect(watchedAd, true);

        // Verify dismiss action
        await tester.tap(find.text('Not Now'));
        expect(canceled, true);
      },
    );

    testWidgets(
      'ArenaRefuelDialog displays VIP instant coin refill without crowns or ad upsell',
      (tester) async {
        bool refueled = false;

        await tester.pumpWidget(
          _wrapWithScreenUtil(
            ArenaRefuelDialog(
              currentCoins: 8,
              requiredCoins: 30,
              isPremium: true,
              onWatchAd: () {
                refueled = true;
              },
              onCancel: () {},
            ),
          ),
        );

        expect(find.text('Not Enough Coins'), findsOneWidget);
        expect(find.text('8 coins'), findsOneWidget);
        expect(find.text('30 coins'), findsOneWidget);
        expect(
          find.text('Add 30 coins right away to enter a 1v1 match.'),
          findsOneWidget,
        );
        expect(find.text('Instant Coin Refill'), findsOneWidget);
        expect(find.text('+30 coins'), findsOneWidget);
        expect(find.byIcon(LucideIcons.zap), findsOneWidget);
        expect(find.byIcon(LucideIcons.crown), findsNothing);
        expect(find.text('Remove Ads with VIP'), findsNothing);
        _expectNoGradients(tester);

        await tester.tap(find.text('Instant Coin Refill'));
        expect(refueled, true);
      },
    );

    testWidgets(
      'ArenaResultDialog renders Win Double Coins CTA without crowns, video camcorder, or gradients',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithScreenUtil(
            ArenaResultDialog(
              isWinner: true,
              myScore: 520,
              rivalScore: 410,
              myCorrectCount: 6,
              rivalCorrectCount: 4,
              myTotalTimeMs: 7400,
              rivalTotalTimeMs: 9100,
              rivalName: 'Challenger',
              payoutCoins: 60,
              myDuelWins: 18,
              rivalDuelWins: 16,
              showConfetti: false,
              onWatchBonusAd: () async => 60,
              onRematch: () {},
              onClose: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Victory'), findsOneWidget);
        expect(find.text('Double Coins'), findsOneWidget);
        expect(find.text('Watch short video'), findsOneWidget);
        expect(find.text('+60 coins'), findsNWidgets(2));
        expect(find.text('Rematch (30 coins)'), findsOneWidget);
        expect(find.text('Share'), findsOneWidget);
        expect(find.text('Back to Arena'), findsOneWidget);
        expect(
          find.byIcon(Icons.play_circle_filled_rounded),
          findsOneWidget,
        );
        expect(find.byIcon(LucideIcons.crown), findsNothing);
        expect(find.byIcon(LucideIcons.video), findsNothing);
        expect(find.byIcon(LucideIcons.shieldAlert), findsNothing);
        _expectNoGradients(tester);
      },
    );

    testWidgets(
      'ArenaResultDialog renders Defeat 20 Coins Back CTA with modern play icon and no crowns',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithScreenUtil(
            ArenaResultDialog(
              isWinner: false,
              myScore: 310,
              rivalScore: 460,
              myCorrectCount: 4,
              rivalCorrectCount: 6,
              myTotalTimeMs: 11200,
              rivalTotalTimeMs: 8400,
              rivalName: 'Challenger',
              payoutCoins: 10,
              showConfetti: false,
              onWatchBonusAd: () async => 20,
              onRematch: () {},
              onClose: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Defeat'), findsOneWidget);
        expect(find.text('Get 20 Coins Back'), findsOneWidget);
        expect(find.text('Watch short video'), findsOneWidget);
        expect(find.text('+20 coins'), findsOneWidget);
        expect(
          find.byIcon(Icons.play_circle_filled_rounded),
          findsOneWidget,
        );
        expect(find.byIcon(LucideIcons.crown), findsNothing);
        expect(find.byIcon(LucideIcons.video), findsNothing);
        expect(find.byIcon(LucideIcons.shieldAlert), findsNothing);
        _expectNoGradients(tester);
      },
    );

    test('ArenaRank.gladiator uses modern award icon rather than crown', () {
      expect(ArenaRank.gladiator.icon, equals(LucideIcons.award));
      for (final rank in ArenaRank.values) {
        expect(rank.icon, isNot(equals(LucideIcons.crown)));
      }
    });

    testWidgets(
      'ArenaRefuelDialog.show Remove Ads with VIP navigates to premium route after dialog pop',
      (tester) async {
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => Scaffold(
                body: TextButton(
                  onPressed: () {
                    ArenaRefuelDialog.show(
                      context: context,
                      currentCoins: 5,
                      onWatchAd: () {},
                    );
                  },
                  child: const Text('Open Refuel'),
                ),
              ),
            ),
            GoRoute(
              path: AppRouter.premiumRoute,
              builder: (_, _) => const Scaffold(body: Text('VIP Destination')),
            ),
          ],
        );

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) => MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Refuel'));
        await tester.pumpAndSettle();

        expect(find.text('Remove Ads with VIP'), findsOneWidget);
        await tester.tap(find.text('Remove Ads with VIP'));
        await tester.pumpAndSettle();

        expect(find.text('VIP Destination'), findsOneWidget);
      },
    );
  });
}
