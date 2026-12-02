import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/pages/idioms_practice_screen.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_practice_scene_card.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_practice_tumbler_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const samplePracticeJson = '''
  {
    "gameType": "idioms",
    "phase": "practice",
    "batchIndex": 1,
    "levels": "1-10",
    "cefr": "A2",
    "difficulty": 1,
    "quests": [
      {
        "id": "P1",
        "level": 1,
        "cefr": "A2",
        "difficulty": 1,
        "word": "PIECE OF CAKE",
        "exercises": [
          {
            "exerciseType": "phraseTumbler",
            "interactionType": "reelLock",
            "word": "PIECE OF CAKE",
            "question": "Spin the reels:",
            "sentencePrefix": "It will be a",
            "sentenceSuffix": ".",
            "connectorWords": ["of"],
            "reels": [
              {"choices": ["piece", "slice"], "correctIndex": 0},
              {"choices": ["cake", "pie"], "correctIndex": 0}
            ],
            "correctAnswer": "PIECE OF CAKE",
            "hint": "Never say slice.",
            "feedbackIfWrong": "Always say piece of cake."
          },
          {
            "exerciseType": "sceneFit",
            "interactionType": "sceneSelect",
            "word": "PIECE OF CAKE",
            "question": "Tap the natural message:",
            "options": [
              "After practice, the presentation was a piece of cake.",
              "Please cut me a piece of cake for dessert."
            ],
            "correctAnswerIndex": 0,
            "correctAnswer": "After practice, the presentation was a piece of cake.",
            "feedbackPerOption": [
              "Natural usage!",
              "Literal dessert trap."
            ],
            "hint": "Look for figurative ease."
          }
        ]
      }
    ]
  }
  ''';

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrap(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (_, _) => MaterialApp(theme: AppTheme.lightTheme, home: child),
    );
  }

  group('IdiomsPracticeScreen', () {
    testWidgets(
      'shows GameShimmerLoading then Idiom Reel Lock and supports hint + Show Answer rescue',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            IdiomsPracticeScreen(
              level: 1,
              random: Random(42),
              assetLoader: (_) async {
                await Future<void>.delayed(const Duration(milliseconds: 60));
                return samplePracticeJson;
              },
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 20));
        expect(find.byType(GameShimmerLoading), findsOneWidget);
        await tester.pumpAndSettle();

        expect(find.byType(IdiomsPracticeTumblerCard), findsOneWidget);
        expect(find.text('Lock Phrase'), findsOneWidget);

        // Hint toggle via PracticePhaseScaffold lightbulb
        await tester.tap(find.byIcon(Icons.lightbulb_outline_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Never say slice.'), findsOneWidget);

        // Initial reels start off-target -> 2 misses reveal Show Answer rescue
        await tester.tap(find.text('Lock Phrase'));
        await tester.pumpAndSettle();
        expect(find.text('Always say piece of cake.'), findsOneWidget);

        await tester.tap(find.text('Lock Phrase'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Show Answer'));
        expect(find.text('Show Answer'), findsOneWidget);

        await tester.tap(find.text('Show Answer'));
        await tester.pumpAndSettle();
        expect(find.text('Next Drill'), findsOneWidget);

        // Advance to Drill 2 (Native Usage Filter)
        await tester.tap(find.text('Next Drill'));
        await tester.pumpAndSettle();
        expect(find.byType(IdiomsPracticeSceneCard), findsOneWidget);
        expect(find.text('Check Usage'), findsOneWidget);

        await tester.ensureVisible(
          find.text('After practice, the presentation was a piece of cake.'),
        );
        await tester.tap(
          find.text('After practice, the presentation was a piece of cake.'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Check Usage'));
        await tester.pumpAndSettle();

        expect(find.text('Natural usage!'), findsOneWidget);
        expect(find.text('Enter Mastery'), findsOneWidget);
      },
    );

    testWidgets('renders GameErrorView on missing JSON and recovers on Retry', (
      tester,
    ) async {
      var fail = true;
      await tester.pumpWidget(
        wrap(
          IdiomsPracticeScreen(
            level: 1,
            assetLoader: (_) async {
              if (fail) throw Exception('Not found');
              return samplePracticeJson;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GameErrorView), findsOneWidget);

      fail = false;
      await tester.ensureVisible(find.text('TRY AGAIN'));
      await tester.tap(find.text('TRY AGAIN'));
      await tester.pumpAndSettle();
      expect(find.byType(IdiomsPracticeTumblerCard), findsOneWidget);
    });
  });
}
