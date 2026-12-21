import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/social_share/domain/entities/share_card_data.dart';
import 'package:vowl/features/social_share/presentation/widgets/milestone_share_card_widget.dart';
import 'package:vowl/features/social_share/presentation/widgets/milestone_share_metric_box.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget wrapCard(
    ShareCardData data, {
    ThemeData? theme,
    double textScale = 1.0,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 844),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: SingleChildScrollView(
              child: MilestoneShareCardWidget(data: data),
            ),
          ),
        ),
      ),
    );
  }

  group('MilestoneShareCardWidget', () {
    testWidgets('renders arenaVictory, duelInvite, referral, rank, and streak cards cleanly in Light and Dark', (tester) async {
      final variants = [
        ShareCardData.fromArenaVictory(
          userName: 'Maya',
          myScore: 95,
          rivalScore: 80,
          rivalName: 'Revo',
          roomCode: 'VOWL42',
          payoutCoins: 50,
        ),
        ShareCardData.fromDuelInvite(
          userName: 'Maya',
          roomCode: 'ROOM99',
        ),
        ShareCardData.fromReferral(
          userName: 'Maya',
          referralCode: 'MAYA100',
        ),
        ShareCardData.fromRank(
          userName: 'Maya',
          rank: 3,
          totalXp: 1400,
          streak: 14,
          isWeekly: true,
        ),
        ShareCardData.fromStreak(
          userName: 'Maya',
          streak: 21,
          totalXp: 2100,
        ),
      ];

      for (final data in variants) {
        await tester.pumpWidget(wrapCard(data, theme: AppTheme.lightTheme));
        await tester.pumpAndSettle();
        expect(find.byType(MilestoneShareMetricBox), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          wrapCard(data, theme: AppTheme.darkTheme, textScale: 2.0),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // Weekly League pill stays strictly single-line without ellipsis or 2-line wrap
      await tester.pumpWidget(
        wrapCard(
          ShareCardData.fromRank(
            userName: 'Maya',
            rank: 1,
            totalXp: 1400,
            streak: 14,
            isWeekly: true,
          ),
          theme: AppTheme.lightTheme,
          textScale: 1.0,
        ),
      );
      await tester.pumpAndSettle();
      final pillText = tester.widget<Text>(find.text('#WEEKLY LEAGUE'));
      expect(pillText.maxLines, 1);
      expect(pillText.overflow, isNot(TextOverflow.ellipsis));
      final pillSize = tester.getSize(find.text('#WEEKLY LEAGUE'));
      expect(pillSize.height, lessThan(20));
    });
  });
}
