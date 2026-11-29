import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TtsVoicePreset', () {
    test('fromId returns matching preset or fallback', () {
      expect(
        TtsVoicePreset.fromId('friendly_teacher'),
        equals(TtsVoicePreset.friendlyTeacher),
      );
      expect(
        TtsVoicePreset.fromId('clear_guide'),
        equals(TtsVoicePreset.clearGuide),
      );
      expect(
        TtsVoicePreset.fromId('british_accent'),
        equals(TtsVoicePreset.britishAccent),
      );
      expect(
        TtsVoicePreset.fromId('australian_accent'),
        equals(TtsVoicePreset.australianAccent),
      );
      expect(
        TtsVoicePreset.fromId('indian_english'),
        equals(TtsVoicePreset.indianEnglish),
      );
      expect(
        TtsVoicePreset.fromId('system_default'),
        equals(TtsVoicePreset.systemDefault),
      );
      expect(
        TtsVoicePreset.fromId('unknown_id'),
        equals(TtsVoicePreset.clearGuide),
      );
      expect(TtsVoicePreset.fromId(null), equals(TtsVoicePreset.clearGuide));
    });

    test('all built-in accent and style voice presets are free', () {
      expect(TtsVoicePreset.friendlyTeacher.isPremium, isFalse);
      expect(TtsVoicePreset.clearGuide.isPremium, isFalse);
      expect(TtsVoicePreset.systemDefault.isPremium, isFalse);
      expect(TtsVoicePreset.britishAccent.isPremium, isFalse);
      expect(TtsVoicePreset.australianAccent.isPremium, isFalse);
      expect(TtsVoicePreset.indianEnglish.isPremium, isFalse);
    });

    test(
      'getSampleSentence returns non-empty friendly text for all presets',
      () {
        for (final preset in TtsVoicePreset.values) {
          final sample = TtsVoiceHelper.getSampleSentence(preset);
          expect(sample, isNotEmpty);
          expect(sample.contains('Hello'), isTrue);
        }
      },
    );
  });

  group('TtsVoiceHelper persistence', () {
    test(
      'savePreset and getSavedPreset round-trip via SharedPreferences',
      () async {
        SharedPreferences.setMockInitialValues({});

        // Defaults to clearGuide when not set
        expect(
          await TtsVoiceHelper.getSavedPreset(),
          equals(TtsVoicePreset.clearGuide),
        );

        // Save clearGuide
        await TtsVoiceHelper.savePreset(TtsVoicePreset.clearGuide);
        expect(
          await TtsVoiceHelper.getSavedPreset(),
          equals(TtsVoicePreset.clearGuide),
        );

        // Save australianAccent
        await TtsVoiceHelper.savePreset(TtsVoicePreset.australianAccent);
        expect(
          await TtsVoiceHelper.getSavedPreset(),
          equals(TtsVoicePreset.australianAccent),
        );
      },
    );

    test('resolveLocaleForPreset returns expected language tags and respects explicitLocale', () {
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.britishAccent),
        'en-GB',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.australianAccent),
        'en-AU',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.indianEnglish),
        'en-IN',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.clearGuide),
        'en-US',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.friendlyTeacher),
        'en-US',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.systemDefault),
        'en-US',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.britishAccent, 'es-ES'),
        'es-ES',
      );
    });
  });

  group('Pro Voice Studio speed & slow practice mode', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      TtsVoiceHelper.invalidateVoiceStudioCache();
    });

    test('persists, clamps, and enforces Pro gating on speed and slow mode', () async {
      // Defaults to 1.0x and slow mode off
      expect(
        await TtsVoiceHelper.getSavedSpeedMultiplier(isPremium: true),
        equals(1.0),
      );
      expect(await TtsVoiceHelper.isSlowPracticeMode(isPremium: true), isFalse);

      // Save speed above range clamps to max 1.5
      await TtsVoiceHelper.saveSpeedMultiplier(2.2);
      expect(
        await TtsVoiceHelper.getSavedSpeedMultiplier(isPremium: true),
        equals(1.5),
      );

      // Save speed below range clamps to min 0.5
      await TtsVoiceHelper.saveSpeedMultiplier(0.2);
      expect(
        await TtsVoiceHelper.getSavedSpeedMultiplier(isPremium: true),
        equals(0.5),
      );

      // Free users always resolve back to 1.0x and slow mode false
      await TtsVoiceHelper.saveSpeedMultiplier(1.25);
      await TtsVoiceHelper.saveSlowPracticeMode(true);
      expect(
        await TtsVoiceHelper.getSavedSpeedMultiplier(isPremium: false),
        equals(1.0),
      );
      expect(
        await TtsVoiceHelper.isSlowPracticeMode(isPremium: false),
        isFalse,
      );
      expect(
        TtsVoiceHelper.getEffectiveSpeedMultiplier(isPremium: false),
        equals(1.0),
      );
      expect(
        TtsVoiceHelper.resolveEffectiveRate(isPremium: false),
        closeTo(TtsVoiceHelper.defaultSpeechRate, 0.0001),
      );
      expect(
        TtsVoiceHelper.scaleExplicitRate(0.4, isPremium: false),
        equals(0.4),
      );

      // Pro with slow mode active resolves to 0.65x clarity pace
      expect(
        TtsVoiceHelper.getEffectiveSpeedMultiplier(isPremium: true),
        equals(TtsVoiceHelper.slowPracticeMultiplier),
      );
      expect(
        TtsVoiceHelper.resolveEffectiveRate(isPremium: true),
        closeTo(0.44 * 0.65, 0.001),
      );
      expect(
        TtsVoiceHelper.scaleExplicitRate(0.4, isPremium: true),
        closeTo(0.4 * 0.65, 0.001),
      );

      // Turning slow mode off restores custom 1.25x speed
      await TtsVoiceHelper.saveSlowPracticeMode(false);
      expect(
        TtsVoiceHelper.getEffectiveSpeedMultiplier(isPremium: true),
        equals(1.25),
      );
      expect(
        TtsVoiceHelper.resolveEffectiveRate(isPremium: true),
        closeTo(0.44 * 1.25, 0.001),
      );
    });
  });
}
