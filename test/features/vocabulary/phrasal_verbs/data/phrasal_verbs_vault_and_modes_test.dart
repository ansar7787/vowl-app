import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_vault_store.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/mastery_blind_recall_input.dart';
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

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            home: Scaffold(
              body: PracticeActionDominoView(
                exercise: domino,
                selectedParticle: null,
                isSolved: false,
                primaryColor: Colors.indigo,
                onSelectCandidate: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Situation'), findsAtLeastNWidgets(1));
      await tester.tap(find.text('Conversation'));
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.text('Your reply'), findsOneWidget);
    },
  );
}
