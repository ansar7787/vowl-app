import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/pages/phrasal_verbs_learn_screen.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/learn_action_timeline.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/learn_bridge_card.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/learn_split_tester.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const sampleItems = [
    PhrasalLearnItem(
      id: 'L1_Q1',
      level: 1,
      cefr: 'A2',
      topicEmoji: '⏰',
      verb: 'WAKE',
      targetParticle: 'UP',
      word: 'WAKE UP',
      pronunciationTip: 'wake UP',
      formalEquivalent: 'awaken',
      separable: true,
      timelineParticles: [
        TimelineParticleOption(
          particle: 'UP',
          phrase: 'WAKE UP',
          isTarget: true,
          beforeEmoji: '😴',
          beforeLabel: 'Asleep',
          afterEmoji: '👀',
          afterLabel: 'Alert',
          meaning: 'Stop sleeping and become alert.',
          example: 'My alarm woke me up at six.',
          textToSpeak: 'Wake up.',
        ),
        TimelineParticleOption(
          particle: 'OUT',
          phrase: 'WAKE OUT',
          isTarget: false,
          beforeEmoji: '🤔',
          beforeLabel: 'Unclear',
          afterEmoji: '🚫',
          afterLabel: 'Unnatural',
          meaning: 'Not used in English.',
          example: 'Say wake up instead.',
          textToSpeak: 'Say wake up.',
        ),
      ],
      physicalVsIdiom: PhysicalVsIdiomBridge(
        physical: 'Open your eyes from sleep.',
        idiom: 'Realize the truth about a situation.',
      ),
      splitDemo: SeparabilityDemo(
        nounLabel: 'your brother',
        pronounLabel: 'him',
        nounSplit: 'Wake your brother up.',
        nounTogether: 'Wake up your brother.',
        pronounValid: 'Wake him up.',
        pronounInvalid: 'Wake up him.',
        rule: 'Pronouns split wake and up.',
      ),
      commonMistake: CommonMistakeNote(
        wrong: 'Wake up him',
        right: 'Wake him up',
        why: 'Pronouns split separable verbs.',
      ),
    ),
    PhrasalLearnItem(
      id: 'L1_Q2',
      level: 1,
      cefr: 'A2',
      topicEmoji: '🧥',
      verb: 'PUT',
      targetParticle: 'ON',
      word: 'PUT ON',
      pronunciationTip: 'put ON',
      formalEquivalent: 'wear',
      separable: true,
      timelineParticles: [
        TimelineParticleOption(
          particle: 'ON',
          phrase: 'PUT ON',
          isTarget: true,
          beforeEmoji: '🥶',
          beforeLabel: 'Cold',
          afterEmoji: '🧥',
          afterLabel: 'Warm',
          meaning: 'Place clothes on your body.',
          example: 'Put it on.',
          textToSpeak: 'Put it on.',
        ),
      ],
      physicalVsIdiom: PhysicalVsIdiomBridge(
        physical: 'Wear clothing.',
        idiom: 'Stage a show.',
      ),
      splitDemo: SeparabilityDemo(
        nounLabel: 'your coat',
        pronounLabel: 'it',
        nounSplit: 'Put your coat on.',
        nounTogether: 'Put on your coat.',
        pronounValid: 'Put it on.',
        pronounInvalid: 'Put on it.',
        rule: 'Put it on.',
      ),
      commonMistake: CommonMistakeNote(
        wrong: 'Put on it',
        right: 'Put it on',
        why: 'Split with it.',
      ),
    ),
  ];

  Widget wrap(WidgetTester tester, Widget child) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (_, _) => MaterialApp(theme: AppTheme.lightTheme, home: child),
    );
  }

  testWidgets(
    'renders GameShimmerLoading while loading (never CircularProgressIndicator)',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          tester,
          PhrasalVerbsLearnScreen(
            level: 1,
            loader: (_) async {
              await Future<void>.delayed(const Duration(milliseconds: 50));
              return sampleItems;
            },
          ),
        ),
      );

      expect(find.byType(GameShimmerLoading), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('shows GameErrorView on load failure and recovers on retry', (
    tester,
  ) async {
    var shouldFail = true;
    await tester.pumpWidget(
      wrap(
        tester,
        PhrasalVerbsLearnScreen(
          level: 1,
          loader: (_) async {
            if (shouldFail) throw Exception('boom');
            return sampleItems;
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

    expect(find.byType(LearnActionTimeline), findsOneWidget);
  });

  testWidgets(
    'supports particle scrub, idiom toggle, split tester, and single footer navigation',
    (tester) async {
      var completed = false;
      await tester.pumpWidget(
        wrap(
          tester,
          PhrasalVerbsLearnScreen(
            level: 1,
            loader: (_) async => sampleItems,
            onCompleted: () => completed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LearnActionTimeline), findsOneWidget);
      expect(find.byType(LearnBridgeCard), findsOneWidget);
      expect(find.byType(LearnSplitTester), findsOneWidget);

      // Scrub particle
      await tester.tap(find.text('WAKE + OUT'));
      await tester.pumpAndSettle();
      expect(find.text('Not used in English.'), findsOneWidget);

      // Toggle Everyday Idiom
      await tester.ensureVisible(find.text('Everyday Idiom'));
      await tester.tap(find.text('Everyday Idiom'));
      await tester.pumpAndSettle();
      expect(find.text('Realize the truth about a situation.'), findsOneWidget);

      // Test pronoun split & wrong trap
      await tester.ensureVisible(find.text('Test "him"'));
      await tester.tap(find.text('Test "him"'));
      await tester.pumpAndSettle();
      expect(find.text('✓ Wake him up.'), findsOneWidget);

      await tester.ensureVisible(find.text('See wrong order trap'));
      await tester.tap(find.text('See wrong order trap'));
      await tester.pumpAndSettle();
      expect(find.text('✗ Avoid: Wake up him.'), findsOneWidget);

      // Single LearnPhaseScaffold footer CTA advances to Verb 2 and completes
      await tester.tap(find.text('Next Verb'));
      await tester.pumpAndSettle();
      expect(find.text('PUT ON'), findsAtLeastNWidgets(1));
      expect(find.text('Start Practice'), findsOneWidget);

      await tester.tap(find.text('Start Practice'));
      await tester.pumpAndSettle();
      expect(completed, isTrue);
    },
  );
}
