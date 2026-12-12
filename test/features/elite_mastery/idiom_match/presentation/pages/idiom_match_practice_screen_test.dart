import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/models/idiom_weak_memory_store.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/pages/idiom_match_practice_screen.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_connections_board.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_weak_review_card.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_word_repair_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const samplePracticeJson = '''
  {
    "gameType": "idiomMatch",
    "phase": "practice",
    "batchIndex": 1,
    "levels": "1-10",
    "cefr": "A2",
    "quests": [
      {
        "id": "ELT_IDIOMMATCH_L1_PRACTICE_Q1",
        "level": 1,
        "cefr": "A2",
        "phase": "practice",
        "boardTitle": "Morning Check-Ins",
        "pairs": [
          {
            "situation": "Calling in mildly sick",
            "idiom": "under the weather",
            "completedSentence": "I am feeling under the weather.",
            "trapNote": "Means unwell."
          },
          {
            "situation": "Effortless quiz",
            "idiom": "a piece of cake",
            "completedSentence": "The quiz was a piece of cake.",
            "trapNote": "Means easy."
          },
          {
            "situation": "Helping strangers relax",
            "idiom": "break the ice",
            "completedSentence": "Her joke helped break the ice.",
            "trapNote": "Means easing tension."
          }
        ],
        "decoyIdiom": "on thin ice",
        "decoyTrapNote": "Risking trouble, not easing tension.",
        "repairSentenceWords": ["The", "test", "was", "a", "slice", "of", "cake."],
        "brokenWordIndex": 4,
        "fixedWord": "piece",
        "repairExplanation": "Always a piece of cake.",
        "hint": "Check the dessert noun."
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

  void setPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('renders GameShimmerLoading and GameErrorView states', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        IdiomMatchPracticeScreen(
          level: 1,
          assetLoader: (_) => Future<String>.delayed(
            const Duration(milliseconds: 50),
            () => samplePracticeJson,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(GameShimmerLoading), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 80));

    await tester.pumpWidget(
      wrap(
        IdiomMatchPracticeScreen(
          key: const ValueKey('practice_error'),
          level: 1,
          assetLoader: (_) async => throw Exception('error'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GameErrorView), findsOneWidget);
  });

  testWidgets(
    'gates CTA, completes Connections Clear + Word Repair, shows hint',
    (tester) async {
      setPhoneViewport(tester);
      var completed = false;
      await tester.pumpWidget(
        wrap(
          IdiomMatchPracticeScreen(
            level: 1,
            assetLoader: (_) async => samplePracticeJson,
            onOverrideComplete: () => completed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(IdiomConnectionsBoard), findsOneWidget);
      expect(find.byType(IdiomWordRepairCard), findsNothing);

      // CTA is gated early
      expect(find.text('Match Pairs (0/3)'), findsOneWidget);
      await tester.tap(find.text('Match Pairs (0/3)'));
      await tester.pump();
      expect(completed, isFalse);

      // Toggle hint
      await tester.tap(find.byIcon(Icons.lightbulb_outline_rounded));
      await tester.pump();
      expect(find.byKey(const Key('practice_hint_banner')), findsOneWidget);
      expect(
        find.byKey(const Key('practice_hint_translate_button')),
        findsOneWidget,
      );

      // Selecting a situation reveals its inline Translate action
      await tester.ensureVisible(find.byKey(const Key('practice_situation_0')));
      await tester.tap(find.byKey(const Key('practice_situation_0')));
      await tester.pump(const Duration(milliseconds: 220));
      expect(
        find.byKey(const Key('practice_situation_translate_button')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('on thin ice'));
      await tester.tap(find.text('on thin ice'));
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.text('Look closely'), findsOneWidget);
      expect(
        find.byKey(const Key('practice_board_feedback_translate_button')),
        findsOneWidget,
      );

      // Match all 3 pairs by text
      final pairs = [
        ('Calling in mildly sick', 'under the weather'),
        ('Effortless quiz', 'a piece of cake'),
        ('Helping strangers relax', 'break the ice'),
      ];
      for (final (sit, idi) in pairs) {
        await tester.ensureVisible(find.text(sit));
        await tester.tap(find.text(sit));
        await tester.pump(const Duration(milliseconds: 220));
        await tester.ensureVisible(find.text(idi));
        await tester.tap(find.text(idi));
        await tester.pump(const Duration(milliseconds: 220));
      }

      expect(find.text('All pairs matched'), findsOneWidget);
      expect(find.byType(IdiomWordRepairCard), findsOneWidget);
      expect(find.text('Tap the Broken Word'), findsOneWidget);

      // Tapping a matched chip displays its completed sentence cleanly for review
      await tester.ensureVisible(
        find.byKey(const Key('practice_matched_chip_0')),
      );
      await tester.tap(find.byKey(const Key('practice_matched_chip_0')));
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.text('I am feeling under the weather.'), findsOneWidget);

      // Tap broken word 'slice' -> fixes to 'piece'
      await tester.ensureVisible(
        find.byKey(const Key('practice_repair_word_4')),
      );
      await tester.tap(find.byKey(const Key('practice_repair_word_4')));
      await tester.pump();

      expect(find.text('Fixed!'), findsOneWidget);
      expect(
        find.byKey(const Key('practice_repair_translate_button')),
        findsOneWidget,
      );
      expect(find.text('Start Mastery'), findsOneWidget);

      await tester.tap(find.text('Start Mastery'));
      await tester.pump();
      expect(completed, isTrue);
    },
  );

  testWidgets(
    'surfaces saved weak idiom refresher from earlier level and clears on Got it',
    (tester) async {
      setPhoneViewport(tester);
      await IdiomWeakMemoryStore.recordWeak(
        const WeakIdiomEntry(
          idiom: 'cut corners',
          sentence: 'Never cut corners on safety.',
          note: 'Avoid cheap shortcuts.',
          fromLevel: 7,
        ),
      );

      await tester.pumpWidget(
        wrap(
          IdiomMatchPracticeScreen(
            level: 1,
            assetLoader: (_) async => samplePracticeJson,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(IdiomWeakReviewCard), findsOneWidget);
      expect(find.text('"cut corners"'), findsOneWidget);

      await tester.tap(find.byKey(const Key('practice_weak_dismiss_btn')));
      await tester.pump();
      expect(find.byType(IdiomWeakReviewCard), findsNothing);
      expect(await IdiomWeakMemoryStore.loadAll(), isEmpty);
    },
  );
}
