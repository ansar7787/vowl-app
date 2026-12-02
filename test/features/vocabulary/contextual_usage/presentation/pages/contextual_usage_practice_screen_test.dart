import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/pages/contextual_usage_practice_screen.dart';

class _MockHapticService extends Mock implements HapticService {}

class _MockTtsService extends Mock implements TtsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockHapticService mockHaptic;
  late _MockTtsService mockTts;

  final sampleItems = [
    ContextualUsagePracticeItem(
      id: 'P1_Q1',
      level: 1,
      cefr: 'A2',
      difficulty: 1,
      wordPair: const ['DAMAGE', 'INJURE'],
      buckets: const [
        ContextBucketRule(
          id: 'A',
          word: 'DAMAGE',
          ruleLabel: 'Objects & Property',
        ),
        ContextBucketRule(
          id: 'B',
          word: 'INJURE',
          ruleLabel: 'People & Bodies',
        ),
      ],
      sortCards: const [
        ContextSortCard(
          id: 'S1',
          sentence: 'Salt water will _____ the bike chain.',
          correctBucket: 'A',
          clueWord: 'bike chain',
          wrongBucketCoach:
              "'Bike chain' is metal equipment, so it takes damage.",
        ),
        ContextSortCard(
          id: 'S2',
          sentence: 'Ice could _____ a neighbor.',
          correctBucket: 'B',
          clueWord: 'neighbor',
          wrongBucketCoach: 'A neighbor is a person — people get injured.',
        ),
      ],
      seamChallenge: const ContextSeamChallenge(
        beforeBlank: "Wear wrist guards so you don't ",
        afterBlank: ' yourself.',
        options: ['damage', 'injure'],
        correctWord: 'injure',
        hint: 'Notice yourself.',
        explanation: 'Bodies get injured.',
      ),
      audioSentence: "Wear wrist guards so you don't injure yourself.",
    ),
    ContextualUsagePracticeItem(
      id: 'P1_Q2',
      level: 1,
      cefr: 'A2',
      difficulty: 1,
      wordPair: const ['ROB', 'STEAL'],
      buckets: const [
        ContextBucketRule(id: 'A', word: 'ROB', ruleLabel: 'Places'),
        ContextBucketRule(id: 'B', word: 'STEAL', ruleLabel: 'Items'),
      ],
      sortCards: const [
        ContextSortCard(
          id: 'S1',
          sentence: 'Do not _____ a bike.',
          correctBucket: 'B',
          clueWord: 'bike',
          wrongBucketCoach: 'A bike is an item.',
        ),
      ],
      seamChallenge: const ContextSeamChallenge(
        beforeBlank: 'They tried to ',
        afterBlank: ' the bank.',
        options: ['rob', 'steal'],
        correctWord: 'rob',
        hint: 'Bank is a place.',
        explanation: 'Places get robbed.',
      ),
      audioSentence: 'They tried to rob the bank.',
    ),
  ];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();
    mockHaptic = _MockHapticService();
    mockTts = _MockTtsService();
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(() => mockTts.isSpeaking).thenReturn(false);
    when(
      () => mockTts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(
      () => mockTts.isSpeakingNotifier,
    ).thenReturn(ValueNotifier<bool>(false));
    when(() => mockTts.speak(any())).thenAnswer((_) async {});
    when(
      () => mockTts.speak(any(), rate: any(named: 'rate')),
    ).thenAnswer((_) async {});
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<TtsService>(mockTts);
  });

  tearDown(() async {
    await di.sl.reset();
  });

  Widget wrap(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (_, _) => MaterialApp(theme: AppTheme.lightTheme, home: child),
    );
  }

  testWidgets('shows GameShimmerLoading while loading', (tester) async {
    final completer = Completer<List<ContextualUsagePracticeItem>>();
    await tester.pumpWidget(
      wrap(
        ContextualUsagePracticeScreen(
          level: 1,
          loader: (_) => completer.future,
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(GameShimmerLoading), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Check & Continue'), findsNothing);
  });

  testWidgets('shows GameErrorView on failure', (tester) async {
    await tester.pumpWidget(
      wrap(
        ContextualUsagePracticeScreen(
          level: 1,
          loader: (_) async => throw Exception('failed'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GameErrorView), findsOneWidget);
  });

  testWidgets('bucket coaching, seam pin completion, and hint wiring work', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      wrap(ContextualUsagePracticeScreen(level: 1, initialItems: sampleItems)),
    );
    await tester.pumpAndSettle();

    // Tap wrong bucket B on S1
    await tester.tap(find.byKey(const Key('practice_bucket_B')));
    await tester.pumpAndSettle();
    expect(
      find.text("'Bike chain' is metal equipment, so it takes damage."),
      findsOneWidget,
    );

    // Tap right bucket A on S1, then right bucket B on S2 -> Rematch card queued
    await tester.tap(find.byKey(const Key('practice_bucket_A')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('practice_bucket_B')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('practice_rematch_badge')), findsOneWidget);

    // Pass S1 rematch with bucket A -> Step 2 unlocks
    await tester.tap(find.byKey(const Key('practice_bucket_A')));
    await tester.pumpAndSettle();

    // Step 2 Seam Pin unlocks & retains Step 1 rules summary
    expect(find.byKey(const Key('practice_step1_summary')), findsOneWidget);
    expect(find.text('DAMAGE: Objects & Property'), findsOneWidget);
    expect(find.byKey(const Key('practice_seam_card')), findsOneWidget);

    // AppBar hint button reveals seam hint
    await tester.tap(find.byTooltip('Hint'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('practice_seam_hint_banner')), findsOneWidget);

    // Toggle Type Recall mode, enter 'injure', and check
    final toggleRecallBtn = find.byKey(
      const Key('practice_seam_toggle_recall_btn'),
    );
    await tester.ensureVisible(toggleRecallBtn);
    await tester.tap(toggleRecallBtn);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('practice_seam_recall_input')),
      'injure',
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(const Key('practice_seam_recall_check_btn')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next (1/2)'));
    await tester.pumpAndSettle();
    expect(find.text('ROB'), findsOneWidget);
  });
}
