import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/vocabulary/topic_vocab/domain/entities/topic_practice_quest.dart';
import 'package:vowl/features/vocabulary/topic_vocab/presentation/pages/topic_vocab_practice_screen.dart';
import 'package:vowl/features/vocabulary/topic_vocab/presentation/widgets/topic_category_tray.dart';
import 'package:vowl/features/vocabulary/topic_vocab/presentation/widgets/topic_fusion_tile.dart';
import 'package:vowl/features/vocabulary/topic_vocab/presentation/widgets/topic_practice_celebration_card.dart';
import 'package:vowl/features/vocabulary/topic_vocab/presentation/widgets/topic_word_peek_sheet.dart';

class MockHapticService extends Mock implements HapticService {}

class MockSoundService extends Mock implements SoundService {}

class MockTtsService extends Mock implements TtsService {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockHapticService mockHaptics;
  late MockSoundService mockSounds;
  late MockTtsService mockTts;
  late MockAuthBloc mockAuthBloc;

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    mockHaptics = MockHapticService();
    mockSounds = MockSoundService();
    mockTts = MockTtsService();
    mockAuthBloc = MockAuthBloc();

    when(() => mockHaptics.selection()).thenAnswer((_) async {});
    when(() => mockHaptics.light()).thenAnswer((_) async {});
    when(() => mockHaptics.heavy()).thenAnswer((_) async {});
    when(() => mockHaptics.warning()).thenAnswer((_) async {});
    when(() => mockHaptics.error()).thenAnswer((_) async {});
    when(() => mockHaptics.success()).thenAnswer((_) async {});

    when(() => mockSounds.playCorrect()).thenAnswer((_) async {});
    when(
      () => mockSounds.playCorrect(comboStep: any(named: 'comboStep')),
    ).thenAnswer((_) async {});
    when(() => mockSounds.playSoftWrong()).thenAnswer((_) async {});

    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(() => mockTts.preWarm()).thenAnswer((_) async {});
    when(
      () => mockTts.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
      ),
    ).thenAnswer((_) async {});

    await di.sl.reset();
    di.sl.registerSingleton<HapticService>(mockHaptics);
    di.sl.registerSingleton<SoundService>(mockSounds);
    di.sl.registerSingleton<TtsService>(mockTts);
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
  });

  Widget buildTestableWidget(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (context, _) => MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: BlocProvider<AuthBloc>.value(
            value: mockAuthBloc,
            child: child,
          ),
        ),
      ),
    );
  }

  group('TopicVocabPracticeScreen', () {
    testWidgets(
      'renders category trays, word pool, and handles sorting interaction',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildTestableWidget(const TopicVocabPracticeScreen(level: 1)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(TopicCategoryTray), findsWidgets);
        expect(find.text('Practice: Word Groups'), findsOneWidget);
        expect(find.byType(TopicFusionTile), findsWidgets);

        // Tap hint icon
        final hintIcon = find.byIcon(Icons.lightbulb_outline_rounded);
        expect(hintIcon, findsOneWidget);
        await tester.tap(hintIcon);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Tap on a word tile from the pool
        final tiles = find.byType(TopicFusionTile);
        if (tiles.evaluate().isNotEmpty) {
          await tester.tap(tiles.first);
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      'shows inline translatable hint banner, non-spoiler long press peek, and board completion',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        addTearDown(tester.view.resetPhysicalSize);

        const quest = TopicPracticeQuest(
          id: 'PRACTICE_TEST_Q1',
          level: 1,
          conceptTitle: 'Thermal Spectrum',
          boards: [
            TopicPracticeBoard(
              targetClusterSize: 3,
              tiles: [
                'Boiling',
                'Scorching',
                'Steaming',
                'Freezing',
                'Icy',
                'Chilly',
              ],
              clusters: [
                TopicPracticeCluster(
                  categoryName: 'Intense Heat',
                  emoji: '🔥',
                  words: ['Boiling', 'Scorching', 'Steaming'],
                  explanation: 'High thermal energy words.',
                ),
                TopicPracticeCluster(
                  categoryName: 'Extreme Cold',
                  emoji: '❄️',
                  words: ['Freezing', 'Icy', 'Chilly'],
                  explanation: 'Sub-zero cold words.',
                ),
              ],
              clues: {
                'catAClue': 'Look for high-temperature liquids and weather.',
                'catBClue': 'Look for sub-zero temperatures and ice.',
              },
            ),
          ],
        );

        await tester.pumpWidget(
          buildTestableWidget(
            const TopicVocabPracticeScreen(level: 1, initialQuests: [quest]),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Tapping Hint shows an inline translatable banner instead of SnackBar
        await tester.tap(find.byIcon(Icons.lightbulb_outline_rounded));
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsNothing);
        expect(find.byType(TopicPracticeCoachingBanner), findsOneWidget);
        expect(
          find.text(
            'Intense Heat hint: Look for high-temperature liquids and weather.',
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(TopicPracticeCoachingBanner),
            matching: find.byType(TranslateButtonWidget),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(TopicPracticeCoachingBanner),
            matching: find.byType(TtsSpeakerButtonWidget),
          ),
          findsOneWidget,
        );

        // Long-pressing an unplaced tile opens TopicWordPeekSheet with clue (no Theme spoiler)
        final freezingTile = find.widgetWithText(TopicFusionTile, 'Freezing');
        await tester.ensureVisible(freezingTile);
        await tester.longPress(freezingTile);
        await tester.pumpAndSettle();

        expect(find.byType(TopicWordPeekSheet), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(TopicWordPeekSheet),
            matching: find.text('Look for sub-zero temperatures and ice.'),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Theme:'), findsNothing);

        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();

        // Wrong tray tap triggers non-punitive coaching banner
        await tester.ensureVisible(freezingTile);
        await tester.tap(freezingTile);
        await tester.pumpAndSettle();

        expect(
          find.textContaining("'Freezing' belongs to Extreme Cold."),
          findsOneWidget,
        );

        // Place all heat words, then all cold words to complete the board
        for (final word in [
          'Boiling',
          'Scorching',
          'Steaming',
          'Freezing',
          'Icy',
          'Chilly',
        ]) {
          final tile = find.widgetWithText(TopicFusionTile, word);
          await tester.ensureVisible(tile);
          await tester.pump(const Duration(milliseconds: 150));
          await tester.tap(tile);
          await tester.pumpAndSettle();
          expect(find.widgetWithText(TopicFusionTile, word), findsNothing);
        }

        expect(find.byType(TopicPracticeCelebrationCard), findsOneWidget);
        expect(find.text('Word Groups Completed!'), findsOneWidget);
        expect(find.text('Start Mastery Challenge'), findsOneWidget);
      },
    );
  });
}
