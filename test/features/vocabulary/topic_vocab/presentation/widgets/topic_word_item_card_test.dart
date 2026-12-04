import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/vocabulary/topic_vocab/domain/entities/topic_learn_quest.dart';
import 'package:vowl/features/vocabulary/topic_vocab/presentation/widgets/topic_word_item_card.dart';

class MockTtsService extends Mock implements TtsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockTtsService mockTts;

  setUpAll(() {
    mockTts = MockTtsService();
    if (di.sl.isRegistered<TtsService>()) {
      di.sl.unregister<TtsService>();
    }
    di.sl.registerSingleton<TtsService>(mockTts);
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(
      () => mockTts.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockTts.preWarm(
        locale: any(named: 'locale'),
        preset: any(named: 'preset'),
      ),
    ).thenAnswer((_) async {});
  });

  tearDownAll(() {
    if (di.sl.isRegistered<TtsService>()) {
      di.sl.unregister<TtsService>();
    }
  });

  testWidgets(
    'TopicWordItemCard renders word, ipa, definition, collocation, TTS and translate',
    (tester) async {
      const wordDetail = TopicWordDetail(
        word: 'Boiling',
        ipa: '/ˈbɔɪ.lɪŋ/',
        definition: 'Liquid heated to 100°C.',
        collocation: 'boiling water',
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (context, _) => const MaterialApp(
            home: Scaffold(
              body: TopicWordItemCard(
                word: wordDetail,
                accentColor: Colors.deepOrange,
                isDark: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Boiling'), findsOneWidget);
      expect(find.text('/ˈbɔɪ.lɪŋ/'), findsOneWidget);
      expect(find.text('Liquid heated to 100°C.'), findsOneWidget);
      expect(find.text('boiling water'), findsOneWidget);
      expect(find.byType(TtsSpeakerButtonWidget), findsOneWidget);
      expect(find.byType(TranslateButtonWidget), findsOneWidget);
    },
  );

  testWidgets(
    'TopicWordItemCard caches translation and toggles cleanly between native and English',
    (tester) async {
      int runnerCalls = 0;
      const wordDetail = TopicWordDetail(
        word: 'Boiling',
        ipa: '/ˈbɔɪ.lɪŋ/',
        definition: 'Liquid heated to 100°C.',
        collocation: 'boiling water',
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (context, _) => MaterialApp(
            home: Scaffold(
              body: TopicWordItemCard(
                word: wordDetail,
                accentColor: Colors.deepOrange,
                isDark: false,
                translationRunnerOverride: (source) async {
                  runnerCalls++;
                  return (
                    text: 'Agua hirviendo a 100°C.\n---\nagua hirviendo',
                    languageCode: 'es-ES',
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byIcon(Icons.translate_rounded));
      await tester.pumpAndSettle();

      expect(runnerCalls, 1);
      expect(find.text('Agua hirviendo a 100°C.'), findsOneWidget);
      expect(find.text('boiling water (agua hirviendo)'), findsOneWidget);
      expect(find.byIcon(Icons.undo_rounded), findsOneWidget);
      verify(() => mockTts.preWarm(locale: 'es-ES')).called(1);

      // Toggle off back to English without re-invoking translation runner
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byIcon(Icons.undo_rounded));
      await tester.pumpAndSettle();

      expect(runnerCalls, 1);
      expect(find.text('Agua hirviendo a 100°C.'), findsNothing);
      expect(find.byIcon(Icons.translate_rounded), findsOneWidget);

      // Re-expand cached translation without extra runner calls
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byIcon(Icons.translate_rounded));
      await tester.pumpAndSettle();

      expect(runnerCalls, 1);
      expect(find.text('Agua hirviendo a 100°C.'), findsOneWidget);
    },
  );

  testWidgets(
    'TopicWordItemCard wraps long words and IPA without overflowing narrow width',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const longWord = TopicWordDetail(
        word: 'Incomprehensible',
        ipa: '/ɪnˌkɒm.prɪˈhen.sə.bəl/',
        definition: 'Impossible to understand completely.',
        collocation: 'incomprehensible jargon',
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (context, _) => const MaterialApp(
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
                child: TopicWordItemCard(
                  word: longWord,
                  accentColor: Colors.indigo,
                  isDark: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Incomprehensible'), findsOneWidget);
      expect(find.text('/ɪnˌkɒm.prɪˈhen.sə.bəl/'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
