import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/home_arena_duel_card.dart';

void main() {
  Widget buildHarness({
    required UserEntity user,
    Size size = const Size(390, 844),
    double textScale = 1.0,
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return ScreenUtilInit(
      designSize: size,
      minTextAdapt: true,
      builder: (context, _) => MediaQuery(
        data: MediaQueryData(
          size: size,
          disableAnimations: true,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(20.r),
                child: HomeArenaDuelCard(user: user),
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('HomeArenaDuelCard', () {
    testWidgets(
      'renders structured header, stakes pill, Play 1v1 CTA, and zero ellipses for new user',
      (tester) async {
        const freshUser = UserEntity(
          id: 'u1',
          email: 'fresh@vowl.app',
          displayName: 'Aria',
        );

        await tester.pumpWidget(buildHarness(user: freshUser));
        await tester.pumpAndSettle();

        expect(find.text('1v1 Duel Arena'), findsOneWidget);
        expect(find.text('Recruit'), findsOneWidget);
        expect(
          find.text('Challenge players in 7 fast word rounds'),
          findsOneWidget,
        );
        expect(find.text('Entry 30 · Win 50'), findsOneWidget);
        expect(find.text('Play 1v1'), findsOneWidget);
        for (final container in tester.widgetList<Container>(
          find.byType(Container),
        )) {
          final dec = container.decoration;
          if (dec is BoxDecoration) {
            expect(dec.gradient, isNull);
          }
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'displays win-loss record pill once player has completed duels',
      (tester) async {
        const duelist = UserEntity(
          id: 'u2',
          email: 'duelist@vowl.app',
          displayName: 'Aria',
          duelWins: 7,
          duelLosses: 2,
        );

        await tester.pumpWidget(
          buildHarness(user: duelist, themeMode: ThemeMode.dark),
        );
        await tester.pumpAndSettle();

        expect(find.text('Contender'), findsOneWidget);
        expect(find.text('7W · 2L'), findsOneWidget);
        expect(find.text('Entry 30 · Win 50'), findsOneWidget);
        expect(find.text('Play 1v1'), findsOneWidget);
        for (final container in tester.widgetList<Container>(
          find.byType(Container),
        )) {
          final dec = container.decoration;
          if (dec is BoxDecoration) {
            expect(dec.gradient, isNull);
          }
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders cleanly without overflow on narrow 320x568 viewport at 2.0x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(320 * 2, 568 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        const duelist = UserEntity(
          id: 'u3',
          email: 'compact@vowl.app',
          duelWins: 16,
          duelLosses: 4,
        );

        await tester.pumpWidget(
          buildHarness(
            user: duelist,
            size: const Size(320, 568),
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1v1 Duel Arena'), findsOneWidget);
        expect(find.text('16W · 4L'), findsOneWidget);
        expect(find.text('Play 1v1'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'mirrors directional chevron cleanly in RTL layouts without overflow',
      (tester) async {
        const duelist = UserEntity(
          id: 'u4',
          email: 'rtl@vowl.app',
          duelWins: 5,
          duelLosses: 1,
        );

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (context, _) => Directionality(
              textDirection: TextDirection.rtl,
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Scaffold(
                    body: Padding(
                      padding: EdgeInsets.all(20.r),
                      child: const HomeArenaDuelCard(user: duelist),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
        expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
