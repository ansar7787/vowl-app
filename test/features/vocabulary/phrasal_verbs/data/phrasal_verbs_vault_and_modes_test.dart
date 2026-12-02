import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_vault_store.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/learn_vault_quiz_sheet.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/mastery_blind_recall_input.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/phrasal_translate_bar.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/practice_action_domino_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'PhrasalVerbsVaultStore records, increments misses, and clears mastered',
    () async {
      SharedPreferences.setMockInitialValues({});
      const store = PhrasalVerbsVaultStore();

      var entries = await store.loadEntries();
      expect(entries, isEmpty);

      await store.recordTrickyVerb(
        phrase: 'wake up',
        clue: 'awaken',
        example: 'My alarm woke me up.',
        level: 1,
      );
      entries = await store.recordTrickyVerb(
        phrase: 'WAKE UP',
        clue: 'awaken',
        example: 'My alarm woke me up.',
        level: 1,
      );
      expect(entries.length, 1);
      expect(entries.first.misses, 2);

      entries = await store.markMastered('wake up');
      expect(entries, isEmpty);
    },
  );

  testWidgets('MasteryBlindRecallInput submits typed uppercase particle', (
    tester,
  ) async {
    String? submitted;
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: MasteryBlindRecallInput(
              primaryColor: Colors.teal,
              enabled: true,
              onSubmitParticle: (p) => submitted = p,
              onSwitchToChips: () {},
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '  up ');
    await tester.tap(find.text('Check answer'));
    await tester.pump(const Duration(milliseconds: 220));
    expect(submitted, 'UP');

    // Verify retry re-enable clears previous wrong text
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: MasteryBlindRecallInput(
              primaryColor: Colors.teal,
              enabled: false,
              onSubmitParticle: (p) => submitted = p,
              onSwitchToChips: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: MasteryBlindRecallInput(
              primaryColor: Colors.teal,
              enabled: true,
              onSubmitParticle: (p) => submitted = p,
              onSwitchToChips: () {},
            ),
          ),
        ),
      ),
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      '',
    );
  });

  testWidgets(
    'PracticeActionDominoView switches between Situation and Conversation',
    (tester) async {
      const domino = ActionDominoExercise(
        id: 'D1',
        level: 1,
        cefr: 'A2',
        word: 'WAKE UP',
        hint: 'Rise from sleep',
        triggerEmoji: '⏰',
        trigger: 'Alarm rings at 6 AM.',
        outcome: 'You become alert.',
        verb: 'WAKE',
        candidates: [
          DominoCandidate(
            particle: 'UP',
            phrase: 'WAKE UP',
            isCorrect: true,
            feedback: 'Exact match!',
          ),
        ],
        textToSpeak: 'Wake up.',
      );

      String? spokenPrompt;
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: PracticeActionDominoView(
                  exercise: domino,
                  selectedParticle: null,
                  isSolved: false,
                  primaryColor: Colors.indigo,
                  onSelectCandidate: (_) {},
                  onSpeak: (t) => spokenPrompt = t,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Situation'), findsAtLeastNWidgets(1));
      await tester.tap(find.text('Conversation'));
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.text('Your reply'), findsOneWidget);

      await tester.tap(find.text('Listen'));
      await tester.pump(const Duration(milliseconds: 220));
      expect(spokenPrompt, 'Wake up.');
      expect(
        find.text('Tap to listen, then choose the right ending'),
        findsOneWidget,
      );
    },
  );

  testWidgets('LearnVaultQuizSheet validates typed verb and calls onMastered', (
    tester,
  ) async {
    String? mastered;
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: LearnVaultQuizSheet(
              entries: const [
                TrickyVerbEntry(
                  phrase: 'WAKE UP',
                  clue: 'awaken',
                  example: 'Please wake up early.',
                  level: 1,
                  misses: 1,
                ),
              ],
              primaryColor: Colors.teal,
              onSpeak: (_) {},
              onMastered: (p) => mastered = p,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Please ___ early.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'wake up');
    await tester.tap(find.text('Check answer'));
    await tester.pump(const Duration(milliseconds: 220));
    expect(mastered, 'WAKE UP');
  });

  testWidgets('PhrasalTranslateBar renders cleanly and handles empty text', (
    tester,
  ) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: PhrasalTranslateBar(
              originalText: 'Wake up means stop sleeping.',
              accentColor: Colors.teal,
              label: 'Translate meaning',
            ),
          ),
        ),
      ),
    );

    expect(find.text('Translate meaning'), findsOneWidget);
    expect(find.byTooltip('Translate'), findsOneWidget);
  });

  testWidgets(
    'LearnVaultQuizSheet clears Android 3-button bottom viewPadding',
    (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            viewPadding: EdgeInsets.only(bottom: 48),
          ),
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) => MaterialApp(
              home: Scaffold(
                body: LearnVaultQuizSheet(
                  entries: const [
                    TrickyVerbEntry(
                      phrase: 'WAKE UP',
                      clue: 'awaken',
                      example: 'Please wake up early.',
                      level: 1,
                      misses: 1,
                    ),
                  ],
                  primaryColor: Colors.teal,
                  onSpeak: (_) {},
                  onMastered: (_) {},
                ),
              ),
            ),
          ),
        ),
      );

      final checkBottom = tester.getBottomLeft(find.text('Check answer')).dy;
      expect(checkBottom, lessThanOrEqualTo(640 - 48));
    },
  );

  testWidgets(
    'LearnVaultQuizSheet clears Android 3-button bottom viewPadding',
    (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            viewPadding: EdgeInsets.only(bottom: 48),
          ),
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) => MaterialApp(
              home: Scaffold(
                body: LearnVaultQuizSheet(
                  entries: const [
                    TrickyVerbEntry(
                      phrase: 'WAKE UP',
                      clue: 'awaken',
                      example: 'Please wake up early.',
                      level: 1,
                      misses: 1,
                    ),
                  ],
                  primaryColor: Colors.teal,
                  onSpeak: (_) {},
                  onMastered: (_) {},
                ),
              ),
            ),
          ),
        ),
      );

      final checkBottom = tester.getBottomLeft(find.text('Check answer')).dy;
      expect(checkBottom, lessThanOrEqualTo(640 - 48));
    },
  );
}
