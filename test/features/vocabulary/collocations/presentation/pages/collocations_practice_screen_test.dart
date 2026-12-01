import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/pages/collocations_practice_screen.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_message_polish_card.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_recall_spell_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const items = [
    CollocationPracticeItem(
      id: 'P1_Q1',
      level: 1,
      cefr: 'A2',
      topicEmoji: '💬',
      senderRole: 'Coworker',
      fullPolishedMessage:
          'Sorry I missed it! I made a mistake and hit heavy traffic.',
      hint: 'Use MAKE for mistakes and HEAVY for traffic.',
      repairs: [
        CollocationRepairTarget(
          flawedPhrase: 'did a mistake',
          prefixText: 'Sorry I missed it! I ',
          suffixText: ' and hit ',
          polishedPhrase: 'made a mistake',
          correctAnchor: 'made',
          anchorChoices: ['made', 'did', 'had'],
          trapFeedback: {'did': "'Did a mistake' is unnatural—say MADE."},
          ruleTip: 'Always MAKE a mistake.',
        ),
        CollocationRepairTarget(
          flawedPhrase: 'big traffic',
          prefixText: '',
          suffixText: '.',
          polishedPhrase: 'heavy traffic',
          correctAnchor: 'heavy',
          anchorChoices: ['heavy', 'big', 'strong'],
          trapFeedback: {'big': 'Use HEAVY for dense traffic.'},
          ruleTip: 'Dense congestion takes HEAVY.',
        ),
      ],
      textToSpeak: 'Sorry I missed it! I made a mistake and hit heavy traffic.',
    ),
  ];

  Future<void> pumpPractice(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        builder: (_, _) => MaterialApp(theme: AppTheme.lightTheme, home: child),
      ),
    );
  }

  testWidgets(
    'shows GameShimmerLoading while loading (never CircularProgressIndicator)',
    (tester) async {
      await pumpPractice(
        tester,
        CollocationsPracticeScreen(
          level: 1,
          loader: (_) async {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            return items;
          },
        ),
      );
      await tester.pump();
      expect(find.byType(GameShimmerLoading), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('shows GameErrorView on failure and recovers on retry', (
    tester,
  ) async {
    var shouldFail = true;
    await pumpPractice(
      tester,
      CollocationsPracticeScreen(
        level: 1,
        loader: (_) async {
          if (shouldFail) throw Exception('failed');
          return items;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GameErrorView), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('TRY AGAIN'));
    await tester.pumpAndSettle();
    expect(find.byType(CollocationMessagePolishCard), findsOneWidget);
  });

  testWidgets(
    'shows inline hint, trap coaching, repairs both spots, and completes',
    (tester) async {
      var completed = false;
      await pumpPractice(
        tester,
        CollocationsPracticeScreen(
          level: 1,
          loader: (_) async => items,
          onPhaseComplete: () => completed = true,
        ),
      );
      await tester.pumpAndSettle();

      // Tap AppBar lightbulb for inline hint (no SnackBar)
      await tester.tap(find.byIcon(Icons.lightbulb_outline_rounded));
      await tester.pumpAndSettle();
      expect(
        find.text('Use MAKE for mistakes and HEAVY for traffic.'),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);

      // Wrong choice triggers trap coaching
      await tester.tap(find.text('did'));
      await tester.pumpAndSettle();
      expect(
        find.text("'Did a mistake' is unnatural—say MADE."),
        findsOneWidget,
      );

      // Fix Spot 1
      await tester.tap(find.text('made'));
      await tester.pumpAndSettle();
      expect(find.text('1/2 fixed'), findsOneWidget);

      // Fix Spot 2
      await tester.tap(find.text('heavy'));
      await tester.pumpAndSettle();
      expect(find.text('All fixed ✓'), findsOneWidget);

      // Finish Practice
      await tester.tap(find.text('Start Challenge'));
      await tester.pumpAndSettle();
      expect(completed, isTrue);
    },
  );

  testWidgets(
    'spotFirst hides highlights until tapped and spell recall bar switches to choices',
    (tester) async {
      const advancedItem = CollocationPracticeItem(
        id: 'P4_Q3',
        level: 4,
        cefr: 'A2',
        topicEmoji: '🤒',
        senderRole: 'Doctor',
        fullPolishedMessage: 'I caught a cold so take medicine.',
        hint: 'Use CATCH + TAKE.',
        spotFirst: true,
        repairs: [
          CollocationRepairTarget(
            flawedPhrase: 'took a cold',
            prefixText: 'I ',
            suffixText: ' so ',
            polishedPhrase: 'caught a cold',
            correctAnchor: 'caught',
            anchorChoices: ['caught', 'took', 'won'],
            trapFeedback: {'took': 'Illnesses are CAUGHT.'},
            ruleTip: 'CATCH a cold.',
          ),
          CollocationRepairTarget(
            flawedPhrase: 'eat medicine',
            prefixText: '',
            suffixText: '.',
            polishedPhrase: 'take medicine',
            correctAnchor: 'take',
            anchorChoices: ['take', 'eat', 'drink'],
            trapFeedback: {'eat': 'Say TAKE medicine.'},
            ruleTip: 'TAKE medicine.',
            isRecallSlot: true,
          ),
        ],
        textToSpeak: 'I caught a cold so take medicine.',
      );

      await pumpPractice(
        tester,
        CollocationsPracticeScreen(
          level: 4,
          loader: (_) async => [advancedItem],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Find 1'), findsOneWidget);
      expect(
        find.text('Tap the awkward phrases in the message above to fix them.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('unspotted_spot_0')));
      await tester.pumpAndSettle();
      expect(find.text('caught'), findsOneWidget);
      await tester.tap(find.text('caught'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('unspotted_spot_1')));
      await tester.pumpAndSettle();
      expect(find.byType(CollocationRecallSpellBar), findsOneWidget);

      await tester.tap(find.text('Need a hint? Show choices'));
      await tester.pumpAndSettle();
      expect(find.byType(CollocationRecallSpellBar), findsNothing);
      await tester.tap(find.text('take'));
      await tester.pumpAndSettle();
      expect(find.text('All fixed ✓'), findsOneWidget);
    },
  );
}
