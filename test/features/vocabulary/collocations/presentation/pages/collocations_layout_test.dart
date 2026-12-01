import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/pages/collocations_learn_screen.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/pages/collocations_practice_screen.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_double_lock_board.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_glue_lab_card.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_mastery_feedback.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_message_polish_card.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_recall_spell_bar.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_mastery_controller.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const longLearnItem = CollocationLearnItem(
    id: 'LONG_LEARN',
    level: 1,
    cefr: 'A2',
    topicEmoji: '🚗',
    sceneLabel: 'Morning Commute During Severe Weather',
    anchor: 'HEAVY',
    partner: 'TRAFFIC',
    pair: 'heavy traffic',
    sentenceWithSlot:
        'Because of the bridge repairs downtown, commuters got stuck in ___ traffic for over forty-five minutes.',
    naturalnessTests: [
      CollocationNaturalnessTest(
        word: 'BIG',
        isNatural: false,
        naturalnessScore: 20,
        feedback:
            'Long feedback explaining why word-for-word translation fails.',
      ),
      CollocationNaturalnessTest(
        word: 'HEAVY',
        isNatural: true,
        naturalnessScore: 100,
        feedback: '100% natural match across weather and commute contexts!',
      ),
    ],
    coreRule: 'Use HEAVY for dense weather, crowds, and busy schedules.',
    siblingPairs: [
      CollocationSiblingPair(pair: 'heavy rain', audioText: 'heavy rain'),
      CollocationSiblingPair(pair: 'heavy snow', audioText: 'heavy snow'),
    ],
    textToSpeak: 'heavy traffic',
  );

  const longPracticeItem = CollocationPracticeItem(
    id: 'LONG_PRACTICE',
    level: 1,
    cefr: 'A2',
    topicEmoji: '💬',
    senderRole: 'Project Coordinator',
    fullPolishedMessage:
        'Sorry for the delayed reply! I made a mistake with the calendar invite and got caught in heavy traffic.',
    hint: 'Use MAKE for mistakes and HEAVY for dense road traffic.',
    repairs: [
      CollocationRepairTarget(
        flawedPhrase: 'did a mistake',
        prefixText: 'Sorry for the delayed reply! I ',
        suffixText: ' with the calendar invite and got caught in ',
        polishedPhrase: 'made a mistake',
        correctAnchor: 'made',
        anchorChoices: ['made', 'did', 'had'],
        trapFeedback: {'did': 'Mistakes always pair with MADE.'},
        ruleTip: 'Always say MAKE a mistake.',
      ),
      CollocationRepairTarget(
        flawedPhrase: 'big traffic',
        prefixText: '',
        suffixText: '.',
        polishedPhrase: 'heavy traffic',
        correctAnchor: 'heavy',
        anchorChoices: ['heavy', 'big', 'strong'],
        trapFeedback: {'big': 'Dense traffic uses HEAVY.'},
        ruleTip: 'Use HEAVY for traffic.',
      ),
    ],
    textToSpeak: 'Sorry for the delayed reply.',
  );

  const longMasteryQuest = VocabularyQuest(
    id: 'LONG_MASTERY',
    type: QuestType.vocabulary,
    subtype: GameSubtype.collocations,
    instruction: 'Lock both natural pairs.',
    difficulty: 1,
    topicEmoji: '🏆',
    contextSentence:
        'Flights across the coastal region were delayed due to ___ ___ all morning.',
    usageExample:
        'I always grab a large cup of ___ ___ before an early presentation.',
    collocations: ['heavy rain', 'strong coffee'],
    evidenceWords: ['heavy', 'strong'],
    options: ['heavy', 'strong', 'big', 'rain', 'coffee', 'wind'],
  );

  Future<void> checkViewport(
    WidgetTester tester, {
    required Size logicalSize,
    required double textScale,
    required Widget child,
  }) async {
    tester.view.physicalSize = Size(
      logicalSize.width * 2,
      logicalSize.height * 2,
    );
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        builder: (_, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: MediaQueryData(
              size: logicalSize,
              textScaler: TextScaler.linear(textScale),
            ),
            child: child,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final scopedRoot = find.byWidgetPredicate(
      (w) =>
          w is CollocationGlueLabCard ||
          w is CollocationMessagePolishCard ||
          w is CollocationRecallSpellBar ||
          w is CollocationDoubleLockBoard ||
          w is CollocationMasteryFeedback,
    );
    final texts = tester.widgetList<Text>(
      find.descendant(of: scopedRoot, matching: find.byType(Text)),
    );
    for (final text in texts) {
      expect(text.overflow, isNot(TextOverflow.ellipsis));
    }
  }

  for (final size in [const Size(320, 568), const Size(430, 932)]) {
    testWidgets(
      'Learn screen renders cleanly at ${size.width}x${size.height} with 1.5x text scale',
      (tester) async {
        await checkViewport(
          tester,
          logicalSize: size,
          textScale: 1.5,
          child: CollocationsLearnScreen(
            level: 1,
            loader: (_) async => [longLearnItem],
          ),
        );
        expect(find.byType(CollocationGlueLabCard), findsOneWidget);
      },
    );

    testWidgets(
      'Practice screen renders cleanly at ${size.width}x${size.height} with 1.5x text scale',
      (tester) async {
        await checkViewport(
          tester,
          logicalSize: size,
          textScale: 1.5,
          child: CollocationsPracticeScreen(
            level: 1,
            loader: (_) async => [longPracticeItem],
          ),
        );
        expect(find.byType(CollocationMessagePolishCard), findsOneWidget);
      },
    );

    testWidgets(
      'Mastery board renders cleanly at ${size.width}x${size.height} with 1.5x text scale',
      (tester) async {
        await checkViewport(
          tester,
          logicalSize: size,
          textScale: 1.5,
          child: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: CollocationDoubleLockBoard(
                quest: longMasteryQuest,
                targetPairs: CollocationsMasteryController.extractTargetPairs(
                  longMasteryQuest,
                ),
                poolTiles: longMasteryQuest.options!,
                usedTiles: const {},
                eliminatedHintTiles: const {},
                activeSentenceIndex: 0,
                selectedFirstTile: null,
                sentence1Locked: false,
                sentence2Locked: false,
                comboStreak: 2,
                sessionXpBonus: 30,
                flashStatus: null,
                shakeCount: 0,
                statusBanner: 'HEAVY = weather; STRONG = flavor.',
                primaryColor: Colors.indigo,
                isCompact: size.height < 600,
                onTapTile: (_) {},
              ),
            ),
          ),
        );
        expect(find.byType(CollocationDoubleLockBoard), findsOneWidget);
      },
    );

    testWidgets(
      'Mastery feedback renders cleanly at ${size.width}x${size.height} with 1.5x text scale',
      (tester) async {
        await checkViewport(
          tester,
          logicalSize: size,
          textScale: 1.5,
          child: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: CollocationMasteryFeedback(
                quest: longMasteryQuest,
                primaryColor: Colors.indigo,
              ),
            ),
          ),
        );
        expect(find.byType(CollocationMasteryFeedback), findsOneWidget);
      },
    );

    testWidgets(
      'Practice spell recall renders cleanly at ${size.width}x${size.height} with 1.5x text scale',
      (tester) async {
        await checkViewport(
          tester,
          logicalSize: size,
          textScale: 1.5,
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: CollocationRecallSpellBar(
                target: longPracticeItem.repairs.first,
                draft: 'm',
                letterBank: const ['a', 'd', 'e', 'r', 's', 't'],
                shakeCount: 0,
                isDark: false,
                onTapLetter: (_) {},
                onBackspace: () {},
                onShowChoices: () {},
              ),
            ),
          ),
        );
        expect(find.byType(CollocationRecallSpellBar), findsOneWidget);
      },
    );
  }
}
