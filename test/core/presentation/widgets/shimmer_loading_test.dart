import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

void main() {
  setUp(() => VowlMotion.lowAnimationModeOverride.value = true);
  tearDown(() => VowlMotion.lowAnimationModeOverride.value = false);

  testWidgets(
    'ShimmerLoading, GameShimmerLoading, ProfileShimmerLoading, HomeShimmerLoading render without ScreenUtilInit across themes',
    (tester) async {
      for (final theme in [
        AppTheme.lightTheme,
        AppTheme.darkTheme,
        AppTheme.midnightTheme,
      ]) {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(size: Size(320, 568)),
            child: MaterialApp(
              theme: theme,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      ShimmerLoading.rounded(
                        width: 120,
                        height: 24,
                        borderRadius: 12,
                      ),
                      const GameShimmerLoading(
                        includeHeader: false,
                        includeFooter: false,
                      ),
                      const ProfileShimmerLoading(),
                      const HomeShimmerLoading(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(GameShimmerLoading), findsOneWidget);
        expect(find.byType(ProfileShimmerLoading), findsOneWidget);
        expect(find.byType(HomeShimmerLoading), findsOneWidget);
        expect(find.byType(HomeHeroLessonSkeleton), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
