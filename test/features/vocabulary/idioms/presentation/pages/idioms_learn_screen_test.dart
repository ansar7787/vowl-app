import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/pages/idioms_learn_screen.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_learn_stepper_card.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_translate_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const sampleBatchJson = '''
  {
    "gameType": "idioms",
    "phase": "learn",
    "batchIndex": 1,
    "levels": "1-10",
    "cefr": "A2",
    "difficulty": 1,
    "quests": [
      {
        "id": "L1_Q1",
        "level": 1,
        "cefr": "A2",
        "difficulty": 1,
        "word": "PIECE OF CAKE",
        "topicTag": "Daily Life",
        "formulaParts": ["PIECE", "OF", "CAKE"],
        "literalImage": "A physical slice of dessert.",
        "figurativeMeaning": "Very easy to accomplish.",
        "plainEnglish": "effortless",
        "register": "Casual • Everyday",
        "origin": "1930s American English.",
        "avoidWhen": "Skip in formal reports.",
        "contextSentence": "The driving test will be a piece of cake.",
        "reactionPrompt": "What did the speaker mean?",
        "reactionChoices": ["Super easy", "Hungry for dessert"],
        "reactionAnswer": "Super easy"
      },
      {
        "id": "L1_Q2",
        "level": 1,
        "cefr": "A2",
        "difficulty": 1,
        "word": "HIT THE SACK",
        "topicTag": "Routine",
        "formulaParts": ["HIT", "THE", "SACK"],
        "literalImage": "Slapping a burlap bag.",
        "figurativeMeaning": "Go to bed and sleep.",
        "plainEnglish": "go to sleep",
        "register": "Casual",
        "origin": "Early 1900s slang.",
        "avoidWhen": "Avoid in formal email.",
        "contextSentence": "It is late, so I will hit the sack.",
        "reactionPrompt": "What is the speaker doing?",
        "reactionChoices": ["Going to sleep", "Packing bags"],
        "reactionAnswer": "Going to sleep"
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

  group('IdiomsLearnScreen', () {
    testWidgets(
      'shows GameShimmerLoading while loading then renders Metaphor Story Stepper',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            IdiomsLearnScreen(
              level: 1,
              assetLoader: (_) async {
                await Future<void>.delayed(const Duration(milliseconds: 80));
                return sampleBatchJson;
              },
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 20));
        expect(find.byType(GameShimmerLoading), findsOneWidget);
        await tester.pumpAndSettle();

        expect(find.byType(IdiomsLearnStepperCard), findsOneWidget);
        expect(find.byType(IdiomsTranslateBar), findsOneWidget);
        expect(find.text('PIECE OF CAKE'), findsOneWidget);
        expect(find.text('A physical slice of dessert.'), findsOneWidget);
        expect(find.text('See meaning'), findsOneWidget);
      },
    );

    testWidgets(
      'steps through 3 beats and gates advance until quick reaction check passes',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            IdiomsLearnScreen(
              level: 1,
              assetLoader: (_) async => sampleBatchJson,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Beat 0 -> Beat 1
        await tester.tap(find.text('See meaning'));
        await tester.pumpAndSettle();
        expect(find.text('Very easy to accomplish.'), findsOneWidget);
        expect(find.text('See example'), findsOneWidget);

        // Beat 1 -> Beat 2
        await tester.tap(find.text('See example'));
        await tester.pumpAndSettle();
        expect(find.text('Next idiom'), findsOneWidget);

        // Wrong reaction shows inline coaching and keeps Next idiom gated
        await tester.ensureVisible(find.text('Hungry for dessert'));
        await tester.tap(find.text('Hungry for dessert'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Check what the speaker means here'),
          findsOneWidget,
        );

        // Next idiom still blocked -> tapping stays on Idiom 1
        await tester.tap(find.text('Next idiom'));
        await tester.pumpAndSettle();
        expect(find.text('Idiom 1 of 2'), findsOneWidget);

        // Correct reaction unlocks Next idiom -> advances to Idiom 2
        await tester.ensureVisible(find.text('Super easy'));
        await tester.tap(find.text('Super easy'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next idiom'));
        await tester.pumpAndSettle();

        expect(find.text('Idiom 2 of 2'), findsOneWidget);
        expect(find.text('HIT THE SACK'), findsOneWidget);
      },
    );

    testWidgets('shows GameErrorView on load failure and recovers on Retry', (
      tester,
    ) async {
      var shouldFail = true;
      await tester.pumpWidget(
        wrap(
          IdiomsLearnScreen(
            level: 1,
            assetLoader: (_) async {
              if (shouldFail) throw Exception('Asset missing');
              return sampleBatchJson;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GameErrorView), findsOneWidget);

      shouldFail = false;
      await tester.ensureVisible(find.text('TRY AGAIN'));
      await tester.tap(find.text('TRY AGAIN'));
      await tester.pumpAndSettle();

      expect(find.byType(IdiomsLearnStepperCard), findsOneWidget);
      expect(find.text('PIECE OF CAKE'), findsOneWidget);
    });
  });
}
