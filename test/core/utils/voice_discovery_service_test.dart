import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await VoiceDiscoveryService.reset();
  });

  group('VoiceDiscoveryService', () {
    test('identifies voice-focused games accurately', () {
      expect(VoiceDiscoveryService.isVoiceFocusedGame('repeatSentence'), isTrue);
      expect(VoiceDiscoveryService.isVoiceFocusedGame('pronunciationFocus'), isTrue);
      expect(VoiceDiscoveryService.isVoiceFocusedGame('shadowingChallenge'), isTrue);
      expect(VoiceDiscoveryService.isVoiceFocusedGame('accentShadowing'), isTrue);
      expect(VoiceDiscoveryService.isVoiceFocusedGame('branchingDialogue'), isTrue);

      expect(VoiceDiscoveryService.isVoiceFocusedGame('flashcards'), isFalse);
      expect(VoiceDiscoveryService.isVoiceFocusedGame('readAndAnswer'), isFalse);
      expect(VoiceDiscoveryService.isVoiceFocusedGame(null), isFalse);
    });

    test('shouldPromptForGameType flips false permanently after markSeen', () async {
      expect(VoiceDiscoveryService.shouldPromptForGameType('repeatSentence'), isTrue);
      expect(VoiceDiscoveryService.shouldPromptForGameType('flashcards'), isFalse);

      await VoiceDiscoveryService.markSeen();
      expect(VoiceDiscoveryService.hasSeenCached, isTrue);
      expect(VoiceDiscoveryService.shouldPromptForGameType('repeatSentence'), isFalse);
    });
  });
}
