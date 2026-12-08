import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/weekly_league_reward_home_card.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final prevWeekKey = WeeklyLeagueRewardHelper.getPreviousWeekKey();

  Widget buildSubject(UserEntity user) {
    return ScreenUtilInit(
      designSize: const Size(393, 852),
      builder: (context, _) => MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: WeeklyLeagueRewardHomeCard(user: user)),
      ),
    );
  }

  group('WeeklyLeagueRewardHomeCard Tests', () {
    testWidgets('renders SizedBox.shrink when user has no unclaimed rewards', (
      tester,
    ) async {
      const user = UserEntity(
        id: 'u_none',
        email: 'none@vowl.app',
        displayName: 'No Reward User',
        previousRank: null,
      );

      await tester.pumpWidget(buildSubject(user));
      await tester.pumpAndSettle();

      expect(find.byType(WeeklyLeagueRewardHomeCard), findsOneWidget);
      expect(find.text('Weekly League Champion'), findsNothing);
      expect(find.text('Claim'), findsNothing);
    });

    testWidgets(
      'renders 1st Place Champion card cleanly with coin icon, Brand Indigo CTA, and zero shadows or gradients',
      (tester) async {
        final championUser = UserEntity(
          id: 'u_champ',
          email: 'champ@vowl.app',
          displayName: 'Champion User',
          previousRank: 1,
          previousRankWeekKey: prevWeekKey,
          claimedWeeklyRewardWeekKeys: const [],
        );

        await tester.pumpWidget(buildSubject(championUser));
        await tester.pumpAndSettle();

        expect(find.text('Weekly League Champion'), findsOneWidget);
        expect(find.text('1st Place · 7d VIP · '), findsOneWidget);
        expect(find.text('500'), findsOneWidget);
        expect(find.byType(VowlCoinIcon), findsOneWidget);
        expect(find.text('Claim'), findsOneWidget);
        expect(find.byIcon(LucideIcons.trophy), findsOneWidget);
        expect(
          tester.widget<Icon>(find.byIcon(LucideIcons.trophy)).color,
          AppColors.amber500,
        );

        // Clean card: no outer shadow and no gradients inside card or CTA
        final outerCard = tester.widget<Container>(find.byType(Container).first);
        final outerDecoration = outerCard.decoration! as BoxDecoration;
        expect(outerDecoration.boxShadow, isNull);
        expect(outerDecoration.gradient, isNull);

        for (final c in tester.widgetList<Container>(find.byType(Container))) {
          final dec = c.decoration;
          if (dec is BoxDecoration) {
            expect(dec.gradient, isNull);
          }
        }
        expect(
          tester.widget<Text>(find.text('Claim')).style!.color,
          Colors.white,
        );
      },
    );

    testWidgets(
      'renders 2nd Place Silver Runner-Up card with prize breakdown',
      (tester) async {
        final silverUser = UserEntity(
          id: 'u_silver',
          email: 'silver@vowl.app',
          displayName: 'Silver User',
          previousRank: 2,
          previousRankWeekKey: prevWeekKey,
          claimedWeeklyRewardWeekKeys: const [],
        );

        await tester.pumpWidget(buildSubject(silverUser));
        await tester.pumpAndSettle();

        expect(find.text('Weekly Silver Runner-Up'), findsOneWidget);
        expect(find.text('2nd Place · 3d VIP · '), findsOneWidget);
        expect(find.text('300'), findsOneWidget);
        expect(find.byType(VowlCoinIcon), findsOneWidget);
        expect(find.text('Claim'), findsOneWidget);
        expect(find.byIcon(LucideIcons.medal), findsOneWidget);
        expect(
          tester.widget<Icon>(find.byIcon(LucideIcons.medal)).color,
          AppColors.slate600,
        );
        expect(
          tester.widget<Text>(find.text('Claim')).style!.color,
          Colors.white,
        );
      },
    );

    testWidgets(
      'renders 3rd Place Bronze Podium card with prize breakdown',
      (tester) async {
        final bronzeUser = UserEntity(
          id: 'u_bronze',
          email: 'bronze@vowl.app',
          displayName: 'Bronze User',
          previousRank: 3,
          previousRankWeekKey: prevWeekKey,
          claimedWeeklyRewardWeekKeys: const [],
        );

        await tester.pumpWidget(buildSubject(bronzeUser));
        await tester.pumpAndSettle();

        expect(find.text('Weekly Bronze Podium'), findsOneWidget);
        expect(find.text('3rd Place · 1d VIP · '), findsOneWidget);
        expect(find.text('200'), findsOneWidget);
        expect(find.byType(VowlCoinIcon), findsOneWidget);
        expect(find.text('Claim'), findsOneWidget);
        expect(find.byIcon(LucideIcons.award), findsOneWidget);
        expect(
          tester.widget<Icon>(find.byIcon(LucideIcons.award)).color,
          const Color(0xFFC2410C),
        );
      },
    );

    testWidgets(
      'renders Top 10 card with Brand Indigo badge and white Claim CTA',
      (tester) async {
        final topTenUser = UserEntity(
          id: 'u_top10',
          email: 'top10@vowl.app',
          displayName: 'Top Ten User',
          previousRank: 5,
          previousRankWeekKey: prevWeekKey,
          claimedWeeklyRewardWeekKeys: const [],
        );

        await tester.pumpWidget(buildSubject(topTenUser));
        await tester.pumpAndSettle();

        expect(find.byIcon(LucideIcons.zap), findsOneWidget);
        expect(
          tester.widget<Icon>(find.byIcon(LucideIcons.zap)).color,
          AppColors.indigo600,
        );
        expect(
          tester.widget<Text>(find.text('Claim')).style!.color,
          Colors.white,
        );
      },
    );
  });
}

