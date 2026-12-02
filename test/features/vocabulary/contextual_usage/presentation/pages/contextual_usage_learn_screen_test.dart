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
import 'package:vowl/features/vocabulary/contextual_usage/presentation/pages/contextual_usage_learn_screen.dart';

class _MockHapticService extends Mock implements HapticService {}

class _MockTtsService extends Mock implements TtsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockHapticService mockHaptic;
  late _MockTtsService mockTts;

  final sampleItems = [
    const ContextualUsageLearnItem(
      id: 'L1_Q1',
      level: 1,
      cefr: 'A2',
      difficulty: 1,
      wordPair: ['DAMAGE', 'INJURE'],
      headlineRule: 'Use DAMAGE for objects; use INJURE for bodies.',
      scenes: [
        ContextSceneStop(
          sceneLabel: 'Car Insurance',
          contextTag: 'Object',
          sentenceBefore: 'A branch can ',
          activeWord: 'damage',
          sentenceAfter: ' your roof.',
          meaningShift: 'Harm to property.',
          whyItWorks: 'Roof is an object.',
          isTrap: false,
          audioSentence: 'A branch can damage your roof.',
        ),
        ContextSceneStop(
          sceneLabel: 'Sports Clinic',
          contextTag: 'Body',
          sentenceBefore: 'A fall can ',
          activeWord: 'injure',
          sentenceAfter: ' your wrist.',
          meaningShift: 'Harm to a person.',
          whyItWorks: 'Wrist is part of a body.',
          isTrap: false,
          audioSentence: 'A fall can injure your wrist.',
        ),
        ContextSceneStop(
          sceneLabel: 'Common Trap',
          contextTag: 'Watch Out',
          sentenceBefore: 'Never ',
          activeWord: 'damage',
          sentenceAfter: ' a driver.',
          meaningShift: 'Use injure for drivers.',
          whyItWorks: 'People get injured.',
          isTrap: true,
          audioSentence: 'Never injure a driver.',
        ),
      ],
      quickMemoryHook: 'Things = DAMAGE; Bodies = INJURE.',
    ),
    const ContextualUsageLearnItem(
      id: 'L1_Q2',
      level: 1,
      cefr: 'A2',
      difficulty: 1,
      wordPair: ['ROB', 'STEAL'],
      headlineRule: 'ROB takes a place; STEAL takes an item.',
      scenes: [
        ContextSceneStop(
          sceneLabel: 'Bank',
          contextTag: 'Place',
          sentenceBefore: 'Thieves ',
          activeWord: 'rob',
          sentenceAfter: ' banks.',
          meaningShift: 'Target a place.',
          whyItWorks: 'Bank is a place.',
          isTrap: false,
          audioSentence: 'Thieves rob banks.',
        ),
        ContextSceneStop(
          sceneLabel: 'Bag',
          contextTag: 'Item',
          sentenceBefore: 'Pickpockets ',
          activeWord: 'steal',
          sentenceAfter: ' wallets.',
          meaningShift: 'Take an item.',
          whyItWorks: 'Wallet is an item.',
          isTrap: false,
          audioSentence: 'Pickpockets steal wallets.',
        ),
        ContextSceneStop(
          sceneLabel: 'Common Trap',
          contextTag: 'Watch Out',
          sentenceBefore: 'Do not say ',
          activeWord: 'rob',
          sentenceAfter: ' a watch.',
          meaningShift: 'Say steal a watch.',
          whyItWorks: 'Watch is an object.',
          isTrap: true,
          audioSentence: 'Say steal a watch.',
        ),
      ],
      quickMemoryHook: 'Place = ROB; Thing = STEAL.',
    ),
  ];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();
    mockHaptic = _MockHapticService();
    mockTts = _MockTtsService();
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(() => mockTts.isSpeaking).thenReturn(false);
    when(
      () => mockTts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => mockTts.speak(any())).thenAnswer((_) async {});
    when(
      () => mockTts.speak(any(), rate: any(named: 'rate')),
    ).thenAnswer((_) async {});
    when(
      () => mockTts.isSpeakingNotifier,
    ).thenReturn(ValueNotifier<bool>(false));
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
    final completer = Completer<List<ContextualUsageLearnItem>>();
    await tester.pumpWidget(
      wrap(
        ContextualUsageLearnScreen(level: 1, loader: (_) => completer.future),
      ),
    );
    await tester.pump();
    expect(find.byType(GameShimmerLoading), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Got It! Continue'), findsNothing);
  });

  testWidgets('shows GameErrorView when loading fails', (tester) async {
    await tester.pumpWidget(
      wrap(
        ContextualUsageLearnScreen(
          level: 1,
          loader: (_) async => throw Exception('asset missing'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GameErrorView), findsOneWidget);
  });

  testWidgets('scrubbing all 3 stops unlocks Next Pair and speaks audio', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      wrap(ContextualUsageLearnScreen(level: 1, initialItems: sampleItems)),
    );
    await tester.pumpAndSettle();
    verify(
      () => mockTts.preWarm(locale: 'en-US'),
    ).called(greaterThanOrEqualTo(1));

    expect(find.text('DAMAGE  vs.  INJURE'), findsOneWidget);
    expect(find.byKey(const Key('learn_memory_hook_card')), findsNothing);

    final ttsBtn = find.byKey(const Key('learn_tts_button'));
    await tester.ensureVisible(ttsBtn);
    await tester.tap(ttsBtn);
    await tester.pump();
    verify(() => mockTts.speak('A branch can damage your roof.')).called(1);

    final slowBtn = find.byKey(const Key('learn_slow_tts_btn'));
    await tester.ensureVisible(slowBtn);
    await tester.tap(slowBtn);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.ensureVisible(ttsBtn);
    await tester.tap(ttsBtn);
    await tester.pump();
    verify(
      () => mockTts.speak('A branch can damage your roof.', rate: 0.35),
    ).called(1);

    await tester.ensureVisible(find.byKey(const Key('learn_scrubber_stop_1')));
    await tester.tap(find.byKey(const Key('learn_scrubber_stop_1')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('learn_scrubber_stop_2')));
    await tester.tap(find.byKey(const Key('learn_scrubber_stop_2')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('learn_memory_hook_card')), findsOneWidget);

    await tester.tap(find.text('Next Pair (1/2)'));
    await tester.pumpAndSettle();
    expect(find.text('ROB  vs.  STEAL'), findsOneWidget);
  });

  testWidgets(
    'surfaces WeakPairsReviewCard when prior mistakes exist and clears on Got it',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = ContextualUsageWeakPairsStore();
      await store.recordMistake(
        wordPair: const ['MISS', 'LOSE'],
        tip: 'Events take miss; objects take lose.',
        exampleSentence: 'Do not miss the bus.',
      );

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        wrap(ContextualUsageLearnScreen(level: 1, initialItems: sampleItems)),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('weak_pairs_review_card')), findsOneWidget);
      expect(find.text('Needs review (1)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('weak_pair_clear_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('weak_pairs_review_card')), findsNothing);
    },
  );
}
