import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_models.dart';

/// Loads `assets/curriculum/onboarding/egg_challenge.json` with a resilient
/// compile-time fallback so the Egg-Crack prologue never stalls or fails.
abstract final class EggChallengeLoader {
  static const String assetPath =
      'assets/curriculum/onboarding/egg_challenge.json';

  static EggChallengeBundle? _cachedBundle;

  /// Loads and caches the [EggChallengeBundle] from bundled JSON assets.
  static Future<EggChallengeBundle> load({AssetBundle? bundle}) async {
    if (bundle == null && _cachedBundle != null) {
      return _cachedBundle!;
    }
    try {
      final raw = await (bundle ?? rootBundle).loadString(assetPath);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final parsed = EggChallengeBundle.fromJson(decoded);
        if (parsed.entryEcho.bubbles.isNotEmpty &&
            parsed.glitchBranches.isNotEmpty &&
            parsed.runeBranches.isNotEmpty) {
          if (bundle == null) {
            _cachedBundle = parsed;
          }
          return parsed;
        }
      }
    } catch (_) {}
    return fallbackBundle;
  }

  /// Emergency fallback mirroring the bundled JSON schema.
  static const EggChallengeBundle fallbackBundle = EggChallengeBundle(
    entryEcho: EchoBubblesRound(
      id: 'echo_umbrella_rain',
      audioText: "Grab an umbrella, it's pouring outside!",
      captionHint: "Grab an umbrella, it's pouring outside!",
      promptLabel: 'Pop the 2 bubbles you hear!',
      hintText: 'Listen for the weather and what you carry.',
      bubbles: [
        BubbleChoice(
          id: 'umbrella',
          emoji: '☂️',
          label: 'Umbrella',
          isCorrect: true,
        ),
        BubbleChoice(
          id: 'pouring',
          emoji: '🌧️',
          label: 'Pouring',
          isCorrect: true,
        ),
        BubbleChoice(
          id: 'pizza',
          emoji: '🍕',
          label: 'Pizza',
          isCorrect: false,
        ),
        BubbleChoice(
          id: 'guitar',
          emoji: '🎸',
          label: 'Guitar',
          isCorrect: false,
        ),
        BubbleChoice(
          id: 'desert',
          emoji: '🌵',
          label: 'Desert',
          isCorrect: false,
        ),
      ],
    ),
    glitchBranches: {
      'guided': GlitchZapRound(
        id: 'glitch_going_home',
        speakerEmoji: '🦉',
        promptTag: 'Everyday Chat',
        instruction: 'Tap the glitching word, then snap the smooth fit!',
        hintText: "Tap the word that sounds off right after 'am'.",
        tokens: ['I', 'am', 'go', 'home', 'now.'],
        glitchIndex: 2,
        replacementOrbs: [
          OrbReplacement(word: 'going', isCorrect: true),
          OrbReplacement(word: 'went', isCorrect: false),
          OrbReplacement(word: 'goes', isCorrect: false),
        ],
      ),
      'challenge': GlitchZapRound(
        id: 'glitch_alarm_off',
        speakerEmoji: '⚡',
        promptTag: 'Real-Life Flow',
        instruction:
            'Tap the word that sounds off, then snap the natural phrase!',
        hintText: 'An alarm rings when it goes ___.',
        tokens: ['Sorry', "I'm", 'late—my', 'alarm', "didn't", 'go', 'up!'],
        glitchIndex: 6,
        replacementOrbs: [
          OrbReplacement(word: 'off!', isCorrect: true),
          OrbReplacement(word: 'down!', isCorrect: false),
          OrbReplacement(word: 'out!', isCorrect: false),
        ],
      ),
    },
    runeBranches: {
      'beginner': RuneLockRound(
        id: 'rune_cafe_order',
        situationEmoji: '☕',
        situationPrompt: 'Order nicely at a café',
        hintText: "Start politely with 'Can I'!",
        orderedChunks: ['Can I', 'get a', 'coffee, please?'],
        audioAfterSnap: 'Can I get a coffee, please?',
      ),
      'intermediate': RuneLockRound(
        id: 'rune_weekend_catchup',
        situationEmoji: '🗓️',
        situationPrompt: 'Friendly weekend plan',
        hintText: "Begin with 'Let's' to suggest an idea!",
        orderedChunks: ["Let's", 'catch up', 'over coffee', 'this weekend!'],
        audioAfterSnap: "Let's catch up over coffee this weekend!",
      ),
      'advanced': RuneLockRound(
        id: 'rune_polite_raincheck',
        situationEmoji: '🚀',
        situationPrompt: 'Polite, fluent raincheck',
        hintText: 'Open warmly before giving the reason!',
        orderedChunks: ["I'd love to,", "but I'm", 'totally swamped', 'today!'],
        audioAfterSnap: "I'd love to, but I'm totally swamped today!",
      ),
    },
  );
}
