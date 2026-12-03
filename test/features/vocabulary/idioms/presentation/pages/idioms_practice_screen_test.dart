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
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_practice_blind_card.dart';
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
          },
          {
            "exerciseType": "blindRecall",
            "interactionType": "letterType",
            "word": "PIECE OF CAKE",
            "question": "Type the missing idiom from memory:",
            "sentencePrefix": "After training, it'll be a",
            "sentenceSuffix": ".",
            "firstLetterHint": "p____ o_ c___",
            "correctAnswer": "PIECE OF CAKE",
            "hint": "Three words ending in cake.",
            "feedbackIfWrong": "Always say piece of cake."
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
        expect(find.text('Check phrase'), findsOneWidget);

        // Hint toggle via PracticePhaseScaffold lightbulb
        await tester.tap(find.byIcon(Icons.lightbulb_outline_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Never say slice.'), findsOneWidget);

        // Initial reels start off-target -> 2 misses reveal Show answer rescue
        await tester.tap(find.text('Check phrase'));
        await tester.pumpAndSettle();
        expect(find.text('Always say piece of cake.'), findsOneWidget);

        await tester.tap(find.text('Check phrase'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Show answer'));
        expect(find.text('Show answer'), findsOneWidget);

        await tester.tap(find.text('Show answer'));
        await tester.pumpAndSettle();
        expect(find.text('Next drill'), findsOneWidget);

        // Advance to Drill 2 (Native Usage Filter)
        await tester.tap(find.text('Next drill'));
        await tester.pumpAndSettle();
        expect(find.byType(IdiomsPracticeSceneCard), findsOneWidget);
        expect(find.text('Check choice'), findsOneWidget);

        await tester.ensureVisible(
          find.text('After practice, the presentation was a piece of cake.'),
        );
        await tester.tap(
          find.text('After practice, the presentation was a piece of cake.'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Check choice'));
        await tester.pumpAndSettle();

        expect(find.text('Natural usage!'), findsOneWidget);
        expect(find.text('Next drill'), findsOneWidget);

        // Advance to Drill 3 (Cold Recall — zero choices shown)
        await tester.tap(find.text('Next drill'));
        await tester.pumpAndSettle();
        expect(find.byType(IdiomsPracticeBlindCard), findsOneWidget);
        expect(find.text('Check answer'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'piece of cake');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Check answer'));
        await tester.pumpAndSettle();
        expect(find.text('Next drill'), findsOneWidget);

        // Drill 1 had misses -> Mistake Retry Queue activates!
        await tester.tap(find.text('Next drill'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Fix missed'), findsOneWidget);
        expect(find.byType(IdiomsPracticeTumblerCard), findsOneWidget);

        // Reveal/pass or cycle on retry round -> solve cleanly via Show answer isn't needed if already fixed, or tap Check phrase?
        // Scroll reels into view before tapping and spin both to match "piece" + "cake"
        await tester.ensureVisible(
          find.byIcon(Icons.chevron_right_rounded).first,
        );
        await tester.tap(find.byIcon(Icons.chevron_right_rounded).first);
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byIcon(Icons.chevron_right_rounded).last,
        );
        await tester.tap(find.byIcon(Icons.chevron_right_rounded).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Check phrase'));
        await tester.pumpAndSettle();
        // If Random(42) needed one more step on either reel, align cleanly via chevron_left:
        if (find.text('Start test').evaluate().isEmpty) {
          await tester.ensureVisible(
            find.byIcon(Icons.chevron_right_rounded).first,
          );
          await tester.tap(find.byIcon(Icons.chevron_right_rounded).first);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Check phrase'));
          await tester.pumpAndSettle();
        }
        expect(find.text('Start test'), findsOneWidget);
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

    testWidgets('Recall retry round allows Show answer after 2 misses', (
      tester,
    ) async {
      const blindOnlyJson = '''
      {
        "gameType": "idioms",
        "phase": "practice",
        "quests": [
          {
            "id": "P_RETRY",
            "level": 1,
            "cefr": "A2",
            "difficulty": 1,
            "word": "PIECE OF CAKE",
            "exercises": [
              {
                "exerciseType": "blindRecall",
                "interactionType": "typeRecall",
                "word": "PIECE OF CAKE",
                "question": "Type the idiom:",
                "sentencePrefix": "It is a",
                "sentenceSuffix": ".",
                "correctAnswer": "PIECE OF CAKE",
                "hint": "Easy task.",
                "feedbackIfWrong": "Say piece of cake."
              }
            ]
          }
        ]
      }
      ''';

      await tester.pumpWidget(
        wrap(
          IdiomsPracticeScreen(
            level: 1,
            assetLoader: (_) async => blindOnlyJson,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Round 1: miss twice -> reveal -> Next drill enters Retry Round.
      for (var i = 0; i < 2; i++) {
        await tester.enterText(find.byType(TextField), 'wrong $i');
        await tester.pump();
        await tester.tap(find.text('Check answer'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('Show answer'));
      await tester.tap(find.text('Show answer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next drill'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Fix missed'), findsOneWidget);

      // Retry Round: miss twice -> Show answer rescue must still be available.
      for (var i = 0; i < 2; i++) {
        await tester.enterText(find.byType(TextField), 'still wrong $i');
        await tester.pump();
        await tester.tap(find.text('Check answer'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Show answer'), findsOneWidget);
      await tester.ensureVisible(find.text('Show answer'));
      await tester.tap(find.text('Show answer'));
      await tester.pumpAndSettle();
      expect(find.text('Start test'), findsOneWidget);
    });

    testWidgets(
      'Recall mode types multi-word idiom using in-app QWERTY keyboard with Spacebar',
      (tester) async {
        const blindJson = '''
        {
          "gameType": "idioms",
          "phase": "practice",
          "quests": [
            {
              "id": "P_KB",
              "level": 1,
              "cefr": "A2",
              "difficulty": 1,
              "word": "HOT TEA",
              "exercises": [
                {
                  "exerciseType": "blindRecall",
                  "interactionType": "typeRecall",
                  "word": "HOT TEA",
                  "question": "Type the phrase:",
                  "sentencePrefix": "Enjoy some",
                  "sentenceSuffix": ".",
                  "correctAnswer": "HOT TEA",
                  "hint": "Two short words.",
                  "feedbackIfWrong": "Say hot tea."
                }
              ]
            }
          ]
        }
        ''';

        await tester.pumpWidget(
          wrap(
            IdiomsPracticeScreen(
              level: 1,
              assetLoader: (_) async => blindJson,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.keyboardType, TextInputType.none);
        expect(field.autocorrect, isFalse);
        expect(field.enableSuggestions, isFalse);

        for (final suffix in ['h', 'o', 't', 'space', 't', 'e', 'a']) {
          final keyFinder = find.byKey(Key('idioms_blind_qwerty_$suffix'));
          await tester.ensureVisible(keyFinder);
          await tester.tap(keyFinder);
          await tester.pump();
        }

        await tester.tap(find.byKey(const Key('idioms_blind_qwerty_submit')));
        await tester.pumpAndSettle();

        expect(find.text('Start test'), findsOneWidget);
      },
    );

    testWidgets(
      'Recall mode with in-app keyboard renders cleanly on 320x568 at 1.4x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.4;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        const blindJson = '''
        {
          "gameType": "idioms",
          "phase": "practice",
          "quests": [
            {
              "id": "P_SM",
              "level": 1,
              "cefr": "A2",
              "difficulty": 1,
              "word": "HOT TEA",
              "exercises": [
                {
                  "exerciseType": "blindRecall",
                  "interactionType": "typeRecall",
                  "word": "HOT TEA",
                  "question": "Type the phrase:",
                  "sentencePrefix": "Enjoy some",
                  "sentenceSuffix": ".",
                  "correctAnswer": "HOT TEA",
                  "hint": "Two short words.",
                  "feedbackIfWrong": "Say hot tea."
                }
              ]
            }
          ]
        }
        ''';

        await tester.pumpWidget(
          wrap(
            IdiomsPracticeScreen(
              level: 1,
              assetLoader: (_) async => blindJson,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('idioms_blind_qwerty_space')),
          findsOneWidget,
        );
      },
    );
  });
}
