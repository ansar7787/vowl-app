import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/vocabulary/antonym_search/data/datasources/antonym_weak_pair_vault.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_tts_helper.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/pages/antonym_search_learn_screen.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/pages/antonym_search_practice_screen.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/antonym_translatable_area.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/learn_reality_panel.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/mastery_weak_vault_sheet.dart';

class _MockTtsService extends Mock implements TtsService {}

class _MockHapticService extends Mock implements HapticService {}

class _MockSoundService extends Mock implements SoundService {}

class _TestAssetBundle extends CachingAssetBundle {
  final String payload;
  _TestAssetBundle(this.payload);

  @override
  Future<String> loadString(String key, {bool cache = true}) async => payload;

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(payload)));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockTtsService mockTts;
  late _MockHapticService mockHaptic;
  late _MockSoundService mockSound;
  late ValueNotifier<bool> speakingNotifier;

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    await di.sl.reset();
    SharedPreferences.setMockInitialValues({});
    mockTts = _MockTtsService();
    mockHaptic = _MockHapticService();
    mockSound = _MockSoundService();
    speakingNotifier = ValueNotifier<bool>(false);

    when(() => mockTts.engineStatus).thenReturn(TtsEngineStatus.ready);
    when(() => mockTts.isSpeaking).thenReturn(false);
    when(() => mockTts.isSpeakingNotifier).thenReturn(speakingNotifier);
    when(
      () => mockTts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(() => mockTts.speak(any())).thenAnswer((_) async {});
    when(
      () => mockTts.speak(any(), locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockSound.playClick()).thenAnswer((_) async {});
    when(
      () => mockSound.playCorrect(comboStep: any(named: 'comboStep')),
    ).thenAnswer((_) async {});
    when(() => mockSound.playSoftWrong()).thenAnswer((_) async {});
    when(() => mockSound.playHint()).thenAnswer((_) async {});

    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    speakingNotifier.dispose();
    await di.sl.reset();
  });

  Widget wrapScreen(Widget child, {AssetBundle? bundle}) {
    final app = ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (context, _) =>
          MaterialApp(theme: AppTheme.lightTheme, home: child),
    );
    return bundle != null
        ? DefaultAssetBundle(bundle: bundle, child: app)
        : app;
  }

  group('AntonymTtsHelper & AntonymTranslatableArea', () {
    test(
      'preWarmConfiguredLanguages warms saved English preset, configured native locale, then restores English preset',
      () async {
        SharedPreferences.setMockInitialValues({
          'translation_target_lang': 'es',
        });

        await AntonymTtsHelper.preWarmConfiguredLanguages();

        verifyInOrder([
          () => mockTts.preWarm(),
          () => mockTts.preWarm(locale: 'es'),
          () => mockTts.preWarm(),
        ]);

        AntonymTtsHelper.speak('Generous');
        verify(() => mockTts.speak('Generous')).called(1);

        AntonymTtsHelper.speak('Generoso', locale: 'es');
        verify(() => mockTts.speak('Generoso', locale: 'es')).called(1);
      },
    );

    testWidgets(
      'AntonymTranslatableArea renders native TTS, pre-warms target locale, and toggles back to EN',
      (tester) async {
        var sourceText = 'Maya gave half her lunch away.';

        await tester.pumpWidget(
          wrapScreen(
            Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => Column(
                  children: [
                    AntonymTranslatableArea(
                      textToTranslate: sourceText,
                      primaryColor: Colors.indigo,
                      translationRunnerOverride: (_) async => (
                        text: 'Maya dio la mitad de su almuerzo.',
                        languageCode: 'es',
                      ),
                      builder: (ctx, action, banner) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(sourceText)),
                              action,
                            ],
                          ),
                          ?banner,
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => sourceText = 'Next sentence.'),
                      child: const Text('CHANGE_SOURCE'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Translate'), findsOneWidget);
        expect(find.text('Original (EN)'), findsNothing);

        // Trigger translation
        await tester.tap(find.byTooltip('Translate'));
        await tester.pumpAndSettle();

        expect(find.text('Maya dio la mitad de su almuerzo.'), findsOneWidget);
        expect(find.text('Original (EN)'), findsOneWidget);
        expect(find.text('EN'), findsOneWidget);
        verify(() => mockTts.preWarm(locale: 'es')).called(1);

        // Native translated speaker speaks in target locale ('es')
        final speakerFinder = find.byType(TtsSpeakerButtonWidget);
        expect(speakerFinder, findsOneWidget);
        await tester.tap(speakerFinder);
        await tester.pumpAndSettle();
        verify(
          () =>
              mockTts.speak('Maya dio la mitad de su almuerzo.', locale: 'es'),
        ).called(1);

        // 1-tap back to English stops audio, pre-warms saved English preset, and preserves toggle
        await tester.tap(find.text('Original (EN)'));
        await tester.pumpAndSettle();
        verify(() => mockTts.stop()).called(greaterThanOrEqualTo(1));
        verify(() => mockTts.preWarm()).called(1);
        expect(find.text('Maya dio la mitad de su almuerzo.'), findsNothing);
        expect(find.text('Translated'), findsOneWidget);

        // 1-tap toggle back to Translated restores cached translation & pre-warms 'es'
        await tester.tap(find.text('Translated'));
        await tester.pumpAndSettle();
        expect(find.text('Maya dio la mitad de su almuerzo.'), findsOneWidget);
        verify(() => mockTts.preWarm(locale: 'es')).called(1);

        // Updating source text resets cached translation cleanly
        await tester.tap(find.text('CHANGE_SOURCE'));
        await tester.pumpAndSettle();
        expect(find.text('Maya dio la mitad de su almuerzo.'), findsNothing);
        expect(find.byTooltip('Translate'), findsOneWidget);
      },
    );
  });

  group('Learn & Practice translation and TTS coverage', () {
    testWidgets(
      'Learn screen pre-warms TTS and provides translate actions across Scene, Reality panels, Tip, and Confusable Note',
      (tester) async {
        tester.view.physicalSize = const Size(780, 1688);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final raw = File(
          'assets/curriculum/vocabulary/antonymSearch_learn_1_10.json',
        ).readAsStringSync();

        await tester.pumpWidget(
          wrapScreen(
            const AntonymSearchLearnScreen(level: 1),
            bundle: _TestAssetBundle(raw),
          ),
        );
        await tester.pumpAndSettle();

        verify(() => mockTts.preWarm()).called(greaterThanOrEqualTo(1));

        // Scene + Active Word Reality panel + Native Tip = 3 collapsed translate actions
        expect(find.byType(TranslateButtonWidget), findsNWidgets(3));

        // Swipe left smoothly switches to Opposite side and marks both viewed
        await tester.timedDrag(
          find.byType(LearnRealityPanel),
          const Offset(-240, 0),
          const Duration(milliseconds: 220),
        );
        await tester.pumpAndSettle();
        expect(find.text('Opposite'), findsOneWidget);
        expect(find.text('Both viewed ✓'), findsOneWidget);
        expect(find.byType(TranslateButtonWidget), findsNWidgets(3));

        // Swipe right returns cleanly to Word side
        await tester.timedDrag(
          find.byType(LearnRealityPanel),
          const Offset(240, 0),
          const Duration(milliseconds: 220),
        );
        await tester.pumpAndSettle();
        expect(find.text('Word'), findsOneWidget);
        await tester.tap(find.text('STINGY'));
        await tester.pumpAndSettle();
        expect(find.text('Opposite'), findsOneWidget);

        // Expand Confusable Drawer adds its own TranslateButtonWidget + English speaker
        await tester.ensureVisible(find.text('Similar word: Frugal'));
        await tester.tap(find.text('Similar word: Frugal'));
        await tester.pumpAndSettle();
        expect(find.byType(TranslateButtonWidget), findsNWidgets(4));
        expect(find.byType(TtsSpeakerButtonWidget), findsNWidgets(2));
      },
    );

    testWidgets(
      'Practice screen pre-warms TTS and provides translate actions across Hint, Story, Feedback, Instruction, Speaker A & Reply',
      (tester) async {
        tester.view.physicalSize = const Size(780, 1688);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final raw = File(
          'assets/curriculum/vocabulary/antonymSearch_practice_1_10.json',
        ).readAsStringSync();

        await tester.pumpWidget(
          wrapScreen(
            const AntonymSearchPracticeScreen(level: 1),
            bundle: _TestAssetBundle(raw),
          ),
        );
        await tester.pumpAndSettle();

        verify(() => mockTts.preWarm()).called(greaterThanOrEqualTo(1));

        // Story Reverser card has TranslateButtonWidget + English TtsSpeakerButtonWidget
        expect(find.byType(TranslateButtonWidget), findsOneWidget);

        // Open Hint -> 2 TranslateButtonWidgets (Hint + Story)
        await tester.tap(find.byIcon(Icons.lightbulb_outline_rounded));
        await tester.pumpAndSettle();
        expect(find.byType(TranslateButtonWidget), findsNWidgets(2));

        // Wrong pick opens Feedback diagnostic banner -> 3 TranslateButtonWidgets
        await tester.ensureVisible(find.text('frugal'));
        await tester.tap(find.text('frugal'));
        await tester.pumpAndSettle();
        expect(find.byType(TranslateButtonWidget), findsNWidgets(3));

        // Complete Story Reverser and move to Counter-Dialogue
        await tester.ensureVisible(find.text('generous'));
        await tester.tap(find.text('generous'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('happy'));
        await tester.tap(find.text('happy'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        // Counter-Dialogue: Instruction + Speaker A Message (2 TranslateButtonWidgets before blanks filled)
        expect(find.byType(TranslateButtonWidget), findsNWidgets(2));

        // Fill both blanks -> Speaker B Reply also unlocks TranslateButtonWidget (3 total)
        await tester.ensureVisible(find.text('lend'));
        await tester.tap(find.text('lend'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('rich'));
        await tester.tap(find.text('rich'));
        await tester.pumpAndSettle();
        expect(find.byType(TranslateButtonWidget), findsNWidgets(3));
      },
    );

    testWidgets(
      'Bottom CTAs clear 48dp Android 3-button system navigation bar across Learn and Practice',
      (tester) async {
        tester.view.physicalSize = const Size(780, 1688); // 390x844 logical
        tester.view.devicePixelRatio = 2.0;
        tester.view.viewPadding = const FakeViewPadding(bottom: 96.0); // 48dp
        tester.view.padding = const FakeViewPadding(bottom: 96.0);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetViewPadding();
          tester.view.resetPadding();
        });

        final learnRaw = File(
          'assets/curriculum/vocabulary/antonymSearch_learn_1_10.json',
        ).readAsStringSync();
        await tester.pumpWidget(
          wrapScreen(
            const AntonymSearchLearnScreen(level: 1),
            bundle: _TestAssetBundle(learnRaw),
          ),
        );
        await tester.pumpAndSettle();

        final learnCtaRect = tester.getRect(find.text('Next Pair'));
        expect(learnCtaRect.bottom, lessThanOrEqualTo(844.0 - 48.0));

        final practiceRaw = File(
          'assets/curriculum/vocabulary/antonymSearch_practice_1_10.json',
        ).readAsStringSync();
        await tester.pumpWidget(
          wrapScreen(
            const AntonymSearchPracticeScreen(level: 1),
            bundle: _TestAssetBundle(practiceRaw),
          ),
        );
        await tester.pumpAndSettle();

        final practiceCtaRect = tester.getRect(
          find.text('Replace 2 highlighted words'),
        );
        expect(practiceCtaRect.bottom, lessThanOrEqualTo(844.0 - 48.0));

        await tester.pumpWidget(
          wrapScreen(
            Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: MasteryWeakVaultSheet(
                  entries: const [
                    WeakOppositeEntry(
                      left: 'GENEROUS',
                      right: 'STINGY',
                      missCount: 1,
                    ),
                  ],
                  vault: const AntonymWeakPairVault(),
                  isTileVoiceEnabled: true,
                  primaryColor: Colors.indigo,
                  onSpeakPair: (_) {},
                  onDismissPair: (_, _) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sheetCtaRect = tester.getRect(find.text('Practice these'));
        expect(sheetCtaRect.bottom, lessThanOrEqualTo(844.0 - 48.0));
      },
    );
  });
}
