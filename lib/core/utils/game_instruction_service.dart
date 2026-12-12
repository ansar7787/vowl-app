import 'package:flutter/material.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Dynamic immutable entity representing resolved visual parameters for active screens.
class GameBriefing {
  final String title;
  final String objective;
  final List<String> rules;
  final IconData icon;
  final String actionText;
  final String tip;

  const GameBriefing({
    required this.title,
    required this.objective,
    required this.rules,
    required this.icon,
    required this.actionText,
    required this.tip,
  });
}

/// Performance-optimized instruction coordinator resolving game descriptions
/// using O(1) static lookup maps and concise, punchy visual instructions.
class GameInstructionService {
  // Private constructor to enforce static utility boundaries
  const GameInstructionService._();

  /// Resolves briefing assets, incorporating Milestone markers for Level 100.
  static GameBriefing getBriefing(
    BuildContext context,
    GameSubtype? type,
    String? fallbackTitle, {
    int level = 1,
  }) {
    final baseBriefing = _getBaseBriefing(type, fallbackTitle, level: level);

    final baseKey =
        type?.name ??
        fallbackTitle?.toLowerCase().replaceAll(' ', '_') ??
        "default";
    final isLevel100 = level == 100;
    final prefix = isLevel100
        ? 'instructions.$baseKey.level_100'
        : 'instructions.$baseKey';

    final title = context.tr(
      '$prefix.title',
      fallback: context.tr(
        'instructions.$baseKey.title',
        fallback: baseBriefing.title,
      ),
    );
    final objective = context.tr(
      '$prefix.objective',
      fallback: context.tr(
        'instructions.$baseKey.objective',
        fallback: baseBriefing.objective,
      ),
    );
    final actionText = context.tr(
      '$prefix.actionText',
      fallback: context.tr(
        'instructions.$baseKey.actionText',
        fallback: baseBriefing.actionText,
      ),
    );

    final rawTip = context.tr(
      '$prefix.tip',
      fallback: context.tr(
        'instructions.$baseKey.tip',
        fallback: baseBriefing.tip,
      ),
    );
    final tip = rawTip;

    final translatedRules = baseBriefing.rules
        .asMap()
        .entries
        .map(
          (e) => context.tr(
            '$prefix.rule_${e.key}',
            fallback: context.tr(
              'instructions.$baseKey.rule_${e.key}',
              fallback: e.value,
            ),
          ),
        )
        .toList();

    return GameBriefing(
      title: title,
      icon: baseBriefing.icon,
      objective: objective,
      rules: translatedRules,
      actionText: actionText,
      tip: tip,
    );
  }

  static GameBriefing _getBaseBriefing(
    GameSubtype? type,
    String? fallbackTitle, {
    int level = 1,
  }) {
    if (type == null) {
      if (fallbackTitle?.toLowerCase() == 'handwriting') {
        return _handwritingBriefing;
      }
      return getDefaultBriefing(fallbackTitle ?? "Quest");
    }

    // Dynamic O(1) map resolution
    final resolved = _briefings[type];
    if (resolved != null) return resolved;

    // --- CATEGORY FALLBACKS ---
    final category = type.category;
    switch (category) {
      case QuestType.speaking:
        return const GameBriefing(
          title: "Voice Mastery",
          icon: Icons.record_voice_over_rounded,
          objective:
              "Tap mic and repeat the phrase clearly at a natural pace. Mastering this skill ensures your spoken English sounds clear and natural in real-world conversations.",
          rules: [
            "Find a quiet place",
            "Speak at a natural pace",
            "Match the example",
          ],
          actionText: "Record Now",
          tip:
              "Record yourself! Comparing your pitch to the model helps master the natural rhythm.",
        );
      case QuestType.listening:
        return const GameBriefing(
          title: "Audio Analysis",
          icon: Icons.headphones_rounded,
          objective:
              "Listen carefully and choose the correct answer option. Mastering audio analysis helps you accurately understand native speakers in real-world conversations.",
          rules: ["Use headphones", "Focus on intonation", "Identify keywords"],
          actionText: "Initialize Feed",
          tip:
              "Close your eyes! Focusing on pure sound helps catch subtle phoneme changes.",
        );
      case QuestType.reading:
        return const GameBriefing(
          title: "Text Comprehension",
          icon: Icons.menu_book_rounded,
          objective:
              "Read the passage carefully and answer the comprehension questions. Mastering reading comprehension allows you to quickly extract key information in the real world.",
          rules: [
            "Read the whole text",
            "Identify main ideas",
            "Check details carefully",
          ],
          actionText: "Analyze Text",
          tip:
              "Scan for keywords first! Don't get stuck on one word; focus on the overall message.",
        );
      case QuestType.writing:
        return const GameBriefing(
          title: "Sentence Construction",
          icon: Icons.edit_note_rounded,
          objective:
              "Arrange the words in the correct order to build a complete sentence. Mastering this skill ensures your written communication is clear, professional, and effective.",
          rules: [
            "Check your spelling",
            "Check punctuation",
            "Structure logically",
          ],
          actionText: "Build Sentence",
          tip:
              "Start with the verb! Finding the action helps the rest of the sentence fall into place.",
        );
      case QuestType.grammar:
        return const GameBriefing(
          title: "Structural Logic",
          icon: Icons.architecture_rounded,
          objective:
              "Fix the underlying structural errors to complete the sentence. Mastering structural rules ensures your English is accurate and easily understood.",
          rules: [
            "Identify errors",
            "Choose the correction",
            "Master the rules",
          ],
          actionText: "Fix Structure",
          tip:
              "Read the sentence out loud in your head! Often, you can 'hear' if a rule is being broken.",
        );
      case QuestType.vocabulary:
        return const GameBriefing(
          title: "Word Power",
          icon: Icons.auto_awesome_rounded,
          objective:
              "Match words to their correct definitions to expand your vocabulary. Expanding your vocabulary helps you express your thoughts precisely in everyday scenarios.",
          rules: [
            "Memorize the meanings",
            "Understand context",
            "Build word bank",
          ],
          actionText: "Acquire Lexicon",
          tip:
              "Visual associations help! Try to link the word to a picture in your mind.",
        );
      case QuestType.accent:
        return const GameBriefing(
          title: "Phonetic Drill",
          icon: Icons.music_note_rounded,
          objective:
              "Focus on rhythm and pitch. Sound exactly like a native speaker. Mastering pronunciation ensures your spoken English sounds clear and natural.",
          rules: [
            "Listen to intonation",
            "Mimic the rhythm",
            "Repeat until perfect",
          ],
          actionText: "Start Drill",
          tip:
              "Over-enunciate! Emphasizing the vowels helps clear up minimal pair confusion.",
        );
      case QuestType.roleplay:
        return const GameBriefing(
          title: "Social Simulation",
          icon: Icons.groups_rounded,
          objective:
              "Navigate social scenarios by selecting the best conversational response. Mastering situational responses ensures you can navigate social interactions with confidence.",
          rules: ["Stay in character", "Think of the goal", "React naturally"],
          actionText: "Enter Scenario",
          tip:
              "Be expressive! The tone is just as important as the words in social interactions.",
        );
      default:
        return getDefaultBriefing(fallbackTitle ?? "Quest");
    }
  }

  // Large centralized static register matching GameSubtypes to their Briefing parameters.
  static const Map<GameSubtype, GameBriefing> _briefings = {
    GameSubtype.academicWord: GameBriefing(
      title: "Academic Word",
      icon: Icons.school_rounded,
      objective:
          "Lock the precise academic word into the claim before the timer runs out, then review a follow-up statement to approve valid usage or flag errors.",
      rules: [
        "Read the claim and lock the right word",
        "Check the follow-up claim for flaws",
        "Swipe right to publish, left to flag",
      ],
      actionText: "Start Review",
      tip:
          "Watch prepositions like 'reason for', 'effect on', and 'explain to' — one tiny word can turn a claim flawed!",
    ),
    GameSubtype.speedSpelling: GameBriefing(
      title: "Speed Spelling",
      icon: Icons.bolt_rounded,
      objective:
          "Listen to the word and read the sentence clue, then spell it fast on the keypad. Double letters aren't given away, so trust your memory!",
      rules: [
        "Listen to the spoken word",
        "Beat the countdown pace bar",
        "Spell cleanly on the reusable keypad",
      ],
      actionText: "Start Spelling",
      tip:
          "Use 0.7x slow playback if you missed a vowel sound, or tap a filled slot to fix a slip!",
    ),
    GameSubtype.idiomMatch: GameBriefing(
      title: "Idiom Match",
      icon: Icons.lightbulb_rounded,
      objective:
          "Read the situation, link the two halves of the matching idiom before time runs out, then say it aloud.",
      rules: [
        "Read the situation clue carefully",
        "Connect the opening and closing halves",
        "Say the full idiom aloud to lock it in",
      ],
      actionText: "Start Rush",
      tip:
          "Watch out for look-alike halves! Picture the real situation instead of translating word by word.",
    ),
    GameSubtype.minimalPairs: GameBriefing(
      title: "Minimal Pairs",
      icon: Icons.hearing_rounded,
      objective:
          "Some English words sound almost exactly the same! Listen carefully, pick the right word, and then say it out loud to lock in the correct pronunciation.",
      rules: [
        "Listen to the word",
        "Pick the matching sound",
        "Speak to confirm your answer",
      ],
      actionText: "Start Listening",
      tip:
          "Pay close attention to the vowels! Notice if they sound quick and relaxed, or long and stretched out.",
    ),
    GameSubtype.consonantClarity: GameBriefing(
      title: "Consonant Clarity",
      icon: Icons.record_voice_over_rounded,
      objective:
          "Let's make your consonants crystal clear! Identify the missing sound, then say the word out loud to practice your pronunciation.",
      rules: [
        "Listen to the target word",
        "Tap the matching consonant",
        "Speak to confirm your answer",
      ],
      actionText: "Start Playing",
      tip:
          "Pay attention to whether your throat vibrates (voiced) or stays still (voiceless) when you make the sound!",
    ),
    GameSubtype.pitchModulation: GameBriefing(
      title: "Pitch Modulation",
      icon: Icons.show_chart_rounded,
      objective:
          "Listen to the speaker's pitch and select the matching modulation pattern to master how English speakers convey energy and emotion through voice. Mastering pronunciation ensures your spoken English sounds clear and natural.",
      rules: [
        "Listen to the phrase",
        "Analyze the pitch contour",
        "Select the correct pattern",
      ],
      actionText: "Identify Pitch",
      tip:
          "Pay attention to whether the voice rises or falls at the end of the phrase to determine its exact meaning!",
    ),
    GameSubtype.pitchPatternMatch: GameBriefing(
      title: "Pitch Pattern Match",
      icon: Icons.music_note_rounded,
      objective:
          "Replicate the musical timing and pitch contour of the full sentence. Mastering pronunciation ensures your spoken English sounds clear and natural.",
      rules: [
        "Listen to the sentence",
        "Analyze the emphasis",
        "Identify the correct pattern",
      ],
      actionText: "Identify Pattern",
      tip:
          "Pay attention to which word is stressed—it completely changes the sentence's meaning!",
    ),
    GameSubtype.shadowingChallenge: GameBriefing(
      title: "Shadowing Challenge",
      icon: Icons.record_voice_over_rounded,
      objective:
          "Listen to the spoken sentence and select the correct phonetic rule that explains how the words link or change. Mastering pronunciation ensures your spoken English sounds clear and natural.",
      rules: [
        "Listen to the phrase closely",
        "Analyze the sound connection",
        "Select the matching rule",
      ],
      actionText: "Identify Pattern",
      tip:
          "Try saying the sentence aloud exactly as you hear it. Feeling the sounds connect in your mouth will reveal the answer!",
    ),
    GameSubtype.wordLinking: GameBriefing(
      title: "Word Linking",
      icon: Icons.link_rounded,
      objective:
          "Native speakers don't pause between every word. They link sounds together to create a smooth, continuous flow. Your goal is to identify exactly where this happens.",
      rules: [
        "Listen to the natural flow",
        "Tap the link between the words",
        "Record yourself saying it",
      ],
      actionText: "Find the Link",
      tip:
          "If a word ends in a consonant and the next starts with a vowel, they usually merge into one smooth sound.",
    ),

    // 2. Speaking
    GameSubtype.repeatSentence: GameBriefing(
      title: "Echo Master",
      icon: Icons.graphic_eq_rounded,
      objective:
          "Listen carefully and repeat the sentence matching cadence and wave patterns. Mastering this skill ensures your spoken English sounds clear and natural in real-world conversations.",
      rules: ["Hold mic to record", "Trace sound wave", "Master the cadence"],
      actionText: "Start Echo",
      tip: "Match the stress rhythm—English flows in stressed clusters!",
    ),
    GameSubtype.speakMissingWord: GameBriefing(
      title: "Vocal Decoder",
      icon: Icons.find_in_page_rounded,
      objective:
          "Read the prompt and speak the missing word clearly to fill the blank. Mastering this skill ensures your spoken English sounds clear and natural in real-world conversations.",
      rules: [
        "Identify the gap",
        "Speak the word clearly",
        "Verify the context",
      ],
      actionText: "Speak Word",
      tip:
          "Look at surrounding nouns and verbs to match singular vs plural context.",
    ),
    GameSubtype.situationSpeaking: GameBriefing(
      title: "Situation Speaking",
      icon: Icons.forum_rounded,
      objective:
          "Read the scenario, decide what you would say in real life, and speak your response. Mastering this helps you sound natural, polite, and confident in everyday English conversations.",
      rules: [
        "Listen to the scenario context",
        "Think about what you would say",
        "Hold the mic and speak naturally",
      ],
      actionText: "Start Situation",
      tip:
          "Don't stress about being perfect. Focus on being polite and clear, just like you would with a real person!",
    ),
    GameSubtype.sceneDescriptionSpeaking: GameBriefing(
      title: "Visual Narrator",
      icon: Icons.image_search_rounded,
      objective:
          "Describe the image scene clearly using descriptive adjectives. Mastering this skill ensures your spoken English sounds clear and natural in real-world conversations.",
      rules: [
        "Analyze the image",
        "Speak descriptive details",
        "Build a narrative",
      ],
      actionText: "Describe Scene",
      tip: "Start with foreground actions, then move to background details.",
    ),
    GameSubtype.yesNoSpeaking: GameBriefing(
      title: "Voice Validator",
      icon: Icons.fact_check_rounded,
      objective:
          "Answer the factual questions firmly with a spoken 'Yes' or 'No'. Mastering this skill ensures your spoken English sounds clear and natural in real-world conversations.",
      rules: [
        "Listen to the question",
        "Speak confirmation clearly",
        "Be quick and clear",
      ],
      actionText: "Validate Voice",
      tip: "Speak with confident, clear pronunciation directly into the mic.",
    ),
    GameSubtype.speakSynonym: GameBriefing(
      title: "Synonym Challenge",
      icon: Icons.library_books_rounded,
      objective:
          "Say a different word that means the exact same thing. Having multiple words for the same idea makes your speaking much more interesting and natural!",
      rules: ["Think of a similar word", "Say it out loud", "Speak clearly"],
      actionText: "Start Speaking",
      tip:
          "Keep it simple! You don't need to use big fancy words—everyday words work perfectly.",
    ),
    GameSubtype.dialogueRoleplay: GameBriefing(
      title: "Scene Architect",
      icon: Icons.theater_comedy_rounded,
      objective:
          "Speak your roleplay script lines with correct emotion and phrasing. Mastering this skill ensures your spoken English sounds clear and natural in real-world conversations.",
      rules: ["Follow the script", "Speak with feeling", "Keep the flow going"],
      actionText: "Enter Scene",
      tip: "Match your voice acting to the simulated character's mood!",
    ),
    GameSubtype.pronunciationFocus: GameBriefing(
      title: "Phonetic Precision",
      icon: Icons.record_voice_over_rounded,
      objective:
          "Perfect mouth movements to pronounce challenging sounds and clusters. Mastering this skill ensures your spoken English sounds clear and natural in real-world conversations.",
      rules: [
        "Focus on mouth shape",
        "Repeat target phoneme",
        "Analyze feedback waves",
      ],
      actionText: "Practice Sound",
      tip: "Pay attention to where your tongue touches the roof of your mouth.",
    ),
    GameSubtype.speakOpposite: GameBriefing(
      title: "Antonym Orator",
      icon: Icons.compare_arrows_rounded,
      objective:
          "Speak the exact opposite meaning of the prompt word. Thinking of opposites rapidly builds a flexible, expressive vocabulary.",
      rules: ["Think of the opposite", "Speak clearly", "Avoid synonyms"],
      actionText: "Speak Opposite",
      tip: "Think magnetically: What is the polar opposite of the given word?",
    ),
    GameSubtype.dailyExpression: GameBriefing(
      title: "Social Fluent",
      icon: Icons.chat_bubble_rounded,
      objective:
          "Master common daily idioms to speak naturally and connect with native speakers in real-world conversations. Mastering this skill ensures your spoken English sounds clear and natural in real-world conversations.",
      rules: [
        "Swipe to reveal idiom",
        "Listen to expression",
        "Review context & usage",
      ],
      actionText: "Speak Now",
      tip: "Emphasize the keywords that carry the main emotional meaning.",
    ),
    // 2. Listening
    GameSubtype.audioFillBlanks: GameBriefing(
      title: "Ink Decoder",
      icon: Icons.water_drop_rounded,
      objective:
          "Let's train your ears to catch every single word. Listen to the sentence, scratch the ink, and type exactly what you hear!",
      rules: [
        "Scratch the ink",
        "Listen for the missing word",
        "Type exactly what you hear",
      ],
      actionText: "Start Decoding",
      tip:
          "Listen carefully to short helper words like 'a', 'the', 'in', or 'at'!",
    ),
    GameSubtype.audioMultipleChoice: GameBriefing(
      title: "Listen & Choose",
      icon: Icons.headphones_rounded,
      objective:
          "Listen carefully to the audio and choose the correct answer from the options.",
      rules: [
        "Tap the center button to listen",
        "Spin or browse the answer options",
        "Tap the correct answer to submit",
      ],
      actionText: "Start",
      tip:
          "Tip: You can tap the center button again anytime if you need to re-listen to the audio.",
    ),
    GameSubtype.audioSentenceOrder: GameBriefing(
      title: "Sentence Builder",
      icon: Icons.waves_rounded,
      objective:
          "Let's put the puzzle pieces together! Listen closely to the speaker and build the exact sentence by placing the scrambled words in the order you hear them.",
      rules: [
        "Listen to the audio clip",
        "Find the first word you hear",
        "Snap the words together in order",
      ],
      actionText: "Let's Build!",
      tip:
          "Don't just guess the grammar! Listen closely to the rhythm and how the speaker links words together.",
    ),
    GameSubtype.audioTrueFalse: GameBriefing(
      title: "Signal Validator",
      icon: Icons.verified_user_rounded,
      objective:
          "Listen to the speaker and verify if the claim is true or false. Mastering audio analysis helps you accurately understand native speakers in real-world conversations.",
      rules: [
        "Analyze the claim",
        "Compare with audio data",
        "Validate or Nullify",
      ],
      actionText: "Begin Validation",
      tip:
          "Be careful of exact details—names, numbers, and dates must match perfectly.",
    ),
    GameSubtype.soundImageMatch: GameBriefing(
      title: "Sound Image Match",
      icon: Icons.headphones_rounded,
      objective:
          "Listen to the audio clip and tap the picture that matches what you hear.",
      rules: [
        "Tap the speaker to listen",
        "Focus on the key words",
        "Choose the matching picture",
      ],
      actionText: "Let's Play",
      tip:
          "Listen for key words like objects, animals, or actions before making your choice.",
    ),
    GameSubtype.fastSpeechDecoder: GameBriefing(
      title: "Fast Speech Decoder",
      icon: Icons.speed_rounded,
      objective:
          "Listen to natural fast English speech and understand connected words. Use the speed dial to slow down audio if needed.",
      rules: [
        "Turn the dial to adjust speed",
        "Listen closely to the audio",
        "Select the matching sentence",
      ],
      actionText: "Start Practice",
      tip:
          "Focus on stressed syllables—they carry the core meaning in fast speech.",
    ),
    GameSubtype.emotionRecognition: GameBriefing(
      title: "Emotion Recognition",
      icon: Icons.sentiment_satisfied_alt_rounded,
      objective:
          "Listen to the speaker's tone of voice and identify how they are feeling. Recognizing emotions helps you understand conversations naturally.",
      rules: [
        "Listen to the audio",
        "Pay attention to tone of voice",
        "Choose the matching emotion",
      ],
      actionText: "Start",
      tip:
          "Rhythm, volume changes, and pauses often express more than the literal words.",
    ),
    GameSubtype.detailSpotlight: GameBriefing(
      title: "Spotlight Search",
      icon: Icons.flashlight_on_rounded,
      objective:
          "Listen for specific names, numbers, or details within the passage. Mastering audio analysis helps you accurately understand native speakers in real-world conversations.",
      rules: ["Scan details", "Listen for target keywords", "Identify match"],
      actionText: "Start Search",
      tip:
          "Note details as you listen—rushing to answer from memory can be tricky!",
    ),
    GameSubtype.listeningInference: GameBriefing(
      title: "Inference Lens",
      icon: Icons.biotech_rounded,
      objective:
          "Listen carefully and figure out what the speaker really means, even if they don't say it directly. This helps you understand real-world English conversations!",
      rules: [
        "Listen to the tone",
        "Understand the context",
        "Pick the hidden meaning",
      ],
      actionText: "Focus Lens",
      tip:
          "Pay close attention to how the speaker sounds, not just the exact words they use!",
    ),
    GameSubtype.ambientId: GameBriefing(
      title: "Spatial Anchor",
      icon: Icons.radar_rounded,
      objective:
          "Sharpen your situational awareness by identifying environments solely through their ambient soundscape, essential for real-world immersion. Mastering audio analysis helps you accurately understand native speakers in real-world conversations.",
      rules: [
        "Listen to background noise",
        "Scan the radar options",
        "Anchor the correct location",
      ],
      actionText: "Anchor Location",
      tip:
          "Close your eyes and visualize the scene! Focus on ambient sounds like footsteps, echoes, wind, or humming machinery.",
    ),
    // 3. Reading
    GameSubtype.readAndAnswer: GameBriefing(
      title: "Insight Analyst",
      icon: Icons.fact_check_rounded,
      objective:
          "Read the passage and select correct answers to comprehension questions. Mastering reading comprehension allows you to quickly extract key information in the real world.",
      rules: ["Refer back to text", "Verify every detail", "Think critically"],
      actionText: "Analyze Text",
      tip:
          "Don't guess! The answer is ALWAYS in the text—you just have to find it.",
    ),
    GameSubtype.findWordMeaning: GameBriefing(
      title: "Lexical Linker",
      icon: Icons.menu_book_rounded,
      objective:
          "Find and match word definitions directly within the passage context. Mastering reading comprehension allows you to quickly extract key information in the real world.",
      rules: ["Analyze context", "Match word to meaning", "Build vocabulary"],
      actionText: "Link Words",
      tip:
          "Context is your best friend! The surrounding words often reveal hidden meanings.",
    ),
    GameSubtype.trueFalseReading: GameBriefing(
      title: "Truth Verifier",
      icon: Icons.verified_user_rounded,
      objective:
          "Determine if statements are true or false based on the text. Mastering reading comprehension allows you to quickly extract key information in the real world.",
      rules: ["Locate the evidence", "Check for nuances", "Validate truth"],
      actionText: "Verify Truth",
      tip: "Be careful of 'absolute' words like 'always', 'never', or 'only'!",
    ),
    GameSubtype.sentenceOrderReading: GameBriefing(
      title: "Structure Architect",
      icon: Icons.architecture_rounded,
      objective:
          "Arrange scrambled sentences into their logical paragraph order. Mastering reading comprehension allows you to quickly extract key information in the real world.",
      rules: ["Find the logic", "Check transitions", "Rebuild the system"],
      actionText: "Rebuild Flow",
      tip:
          "Look for transition words like 'however', 'moreover', and 'finally'.",
    ),
    GameSubtype.readingSpeedCheck: GameBriefing(
      title: "Velocity Reader",
      icon: Icons.speed_rounded,
      objective:
          "Test your reading speed and comprehension under a timer. Mastering reading comprehension allows you to quickly extract key information in the real world.",
      rules: ["Read fast", "Maintain accuracy", "Beat the timer"],
      actionText: "Race Timer",
      tip:
          "Don't subvocalize (read out loud in your head)! Let your eyes glide over the text.",
    ),
    GameSubtype.guessTitle: GameBriefing(
      title: "Name That Story",
      icon: Icons.title_rounded,
      objective:
          "Read the story and figure out the main point. Picking the right title proves you understand the whole picture, not just a random detail.",
      rules: [
        "Read the whole story",
        "Find the main point",
        "Drag the best title",
      ],
      actionText: "Play Now",
      tip:
          "Don't get tricked by a word that only appeared once. A good title summarizes the entire text!",
    ),
    GameSubtype.readAndMatch: GameBriefing(
      title: "Read & Match",
      icon: Icons.extension_rounded,
      objective:
          "Connect the words on the left to their correct meanings on the right. Match all pairs to complete the level.",
      rules: [
        "Tap a word on the left",
        "Tap its meaning on the right",
        "Clear all matches to win",
      ],
      actionText: "Match Items",
      tip: "Read each meaning carefully before tapping your match.",
    ),
    GameSubtype.paragraphSummary: GameBriefing(
      title: "Summary Sieve",
      icon: Icons.short_text_rounded,
      objective:
          "Select the single sentence that best summarizes the paragraph. Mastering reading comprehension allows you to quickly extract key information in the real world.",
      rules: ["Filter out details", "Find the main point", "Stay objective"],
      actionText: "Summarize Now",
      tip:
          "Avoid sentences that only mention one small detail; look for the overarching idea!",
    ),
    GameSubtype.readingInference: GameBriefing(
      title: "Subtext Sleuth",
      icon: Icons.biotech_rounded,
      objective:
          "Identify implications in the text that are not explicitly stated. Mastering reading comprehension allows you to quickly extract key information in the real world.",
      rules: ["Read between lines", "Detect subtext", "Infer correctly"],
      actionText: "Deduce Subtext",
      tip: "The author's tone and choice of words often hide a deeper meaning.",
    ),
    GameSubtype.readingConclusion: GameBriefing(
      title: "Logical Finisher",
      icon: Icons.last_page_rounded,
      objective:
          "Predict the most logical conclusion based on the reading text. Mastering reading comprehension allows you to quickly extract key information in the real world.",
      rules: ["Follow the logic", "Predict outcome", "Verify with evidence"],
      actionText: "Predict Final",
      tip:
          "Follow the clues the author left! Where does the logic naturally lead?",
    ),
    GameSubtype.clozeTest: GameBriefing(
      title: "Context Mastery",
      icon: Icons.format_color_text_rounded,
      objective:
          "Drag the correct word into the blank to complete the sentence. Mastering reading comprehension allows you to quickly extract key information in the real world.",
      rules: [
        "Read the full context",
        "Check the grammar fit",
        "Dock the word",
      ],
      actionText: "Fill Gaps",
      tip:
          "Reading the surrounding words is crucial. Context gives away the required part of speech!",
    ),
    GameSubtype.skimmingScanning: GameBriefing(
      title: "Skim & Scan",
      icon: Icons.search_rounded,
      objective:
          "Scan the text fast to locate specific facts or main ideas. Mastering reading comprehension allows you to quickly extract key information in the real world.",
      rules: [
        "Speed is crucial",
        "Ignore filler words",
        "Locate specific data points",
      ],
      actionText: "Start Scanning",
      tip:
          "Use your eyes like a radar! Hunt for capital letters or numbers first.",
    ),
    // 4. Writing
    GameSubtype.sentenceBuilder: GameBriefing(
      title: "Sentence Architect",
      icon: Icons.architecture_rounded,
      objective:
          "Connect the scattered word fragments to build a natural-sounding sentence. It's a great way to develop an instinctive feel for how native speakers put words together.",
      rules: [
        "Find the main subject",
        "Identify the verb",
        "Complete the thought",
      ],
      actionText: "Build Sentence",
      tip:
          "Start with 'who' or 'what' the sentence is about, then look for the action word!",
    ),
    GameSubtype.completeSentence: GameBriefing(
      title: "Complete Sentence",
      icon: Icons.edit_note_rounded,
      objective:
          "Read the sentence and find the missing word. Select the word that fits grammatically, then spell it to lock in your answer.",
      rules: [
        "Read the whole sentence",
        "Select the missing word",
        "Spell it correctly",
      ],
      actionText: "Let's Go!",
      tip:
          "Read the sentence out loud in your head. Your intuition will often tell you which word belongs before you look at the options!",
    ),
    GameSubtype.describeSituationWriting: GameBriefing(
      title: "Context Scribe",
      icon: Icons.description_rounded,
      objective:
          "Tap the floating emojis to discover keywords and write a descriptive paragraph based on the scenario. Mastering this skill ensures your written communication is clear, professional, and effective.",
      rules: [
        "Tap emojis for keywords",
        "Use vivid adjectives",
        "Be specific & clear",
      ],
      actionText: "Scribe Scene",
      tip: "Use sensory words! Describe what is seen, heard, or felt.",
    ),
    GameSubtype.fixTheSentence: GameBriefing(
      title: "Clarity Editor",
      icon: Icons.edit_rounded,
      objective:
          "Find the mistake in the sentence! Scrub the wrong word to erase it, then type the correct word to make the sentence clear and natural.",
      rules: ["Locate the error", "Scrub to erase it", "Type the correct word"],
      actionText: "Fix the Sentence",
      tip:
          "Read the sentence out loud! If something sounds a little weird, that's probably the word you need to scrub.",
    ),
    GameSubtype.shortAnswerWriting: GameBriefing(
      title: "Briefing Pro",
      icon: Icons.short_text_rounded,
      objective:
          "Write a brief, concise, and direct response to the prompt using the required keywords. Mastering this skill ensures your written communication is clear, professional, and effective.",
      rules: [
        "Use all required keywords",
        "Check grammar and punctuation",
        "Write naturally and clearly",
      ],
      actionText: "Submit Answer",
      tip: "Don't overcomplicate it! Simple, direct sentences are the best.",
    ),
    GameSubtype.clauseConnector: GameBriefing(
      title: "Clause Connector",
      icon: Icons.add_link_rounded,
      objective:
          "Drag the correct connector to link the two clauses together. Connecting short sentences makes your English flow much more naturally in real conversations.",
      rules: [
        "Read both parts carefully",
        "Find the logical link",
        "Drop the correct connector",
      ],
      actionText: "Link Clauses",
      tip:
          "Think about the relationship. Is it showing a result (so), a contrast (but), or adding info (and)?",
    ),
    GameSubtype.opinionWriting: GameBriefing(
      title: "Opinion Writing",
      icon: Icons.rate_review_rounded,
      objective:
          "Read each prompt carefully, then choose the statements that express personal opinions or facts as requested.",
      rules: [
        "Read the prompt carefully",
        "Choose the best statements",
        "Check your answer",
      ],
      actionText: "Start Practice",
      tip:
          "Facts can be proven with evidence. Opinions express personal feelings, beliefs, or judgements.",
    ),
    GameSubtype.dailyJournal: GameBriefing(
      title: "Daily Chronicler",
      icon: Icons.auto_stories_rounded,
      objective:
          "Read the prompt and write a short personal journal reflection. Mastering this skill ensures your written communication is clear, professional, and effective.",
      rules: [
        "Be reflective",
        "Use appropriate tenses",
        "Focus on clear narrative",
      ],
      actionText: "Log Entry",
      tip:
          "Use sequential markers like 'First', 'Later', and 'Eventually' to organize your thoughts.",
    ),
    GameSubtype.summarizeStoryWriting: GameBriefing(
      title: "Essence Extractor",
      icon: Icons.compress_rounded,
      objective:
          "Read the story and arrange the key events in chronological order to form a concise summary. Mastering this skill ensures your written communication is clear, professional, and effective.",
      rules: [
        "Read carefully",
        "Sequence the events",
        "Exclude incorrect details",
      ],
      actionText: "Summarize Now",
      tip:
          "A good summary only includes events that actually happened in the story!",
    ),
    GameSubtype.writingEmail: GameBriefing(
      title: "Email Expert",
      icon: Icons.alternate_email_rounded,
      objective:
          "Compose a professional and contextually appropriate email by arranging its key parts. Mastering this skill ensures your written communication is clear, professional, and effective.",
      rules: [
        "Use right greeting",
        "State clear purpose",
        "Use formal closing",
      ],
      actionText: "Send Mail",
      tip:
          "Clear subject lines and direct greetings set the professional tone.",
    ),
    GameSubtype.correctionWriting: GameBriefing(
      title: "Syntax Auditor",
      icon: Icons.fact_check_rounded,
      objective:
          "Identify and replace the errored syntax phrase. Mastering this skill ensures your written communication is clear, professional, and effective.",
      rules: [
        "Identify the error",
        "Select correct syntax",
        "Ensure 100% accuracy",
      ],
      actionText: "Audit Syntax",
      tip:
          "Read the sentence out loud in your head! Clunky phrasing often reveals the grammatical flaw.",
    ),
    GameSubtype.essayDrafting: GameBriefing(
      title: "Essay Drafting",
      icon: Icons.article_rounded,
      objective:
          "Look at the empty hex slots (e.g., REQUEST, CURRENT PROBLEM). Grab the sentence cards from the bottom (using the dotted drag handles) and drag and drop them into their correct logical slots. (If you make a mistake, just tap a filled slot to remove the card and send it back to the bottom).",
      rules: [
        "Check the empty slots",
        "Drag the sentence cards",
        "Fill all slots to submit",
      ],
      actionText: "Start Drafting",
      tip:
          "Pay attention to the labels on the hex slots—they tell you exactly what kind of sentence belongs there!",
    ),
    // 5. Grammar
    GameSubtype.grammarQuest: GameBriefing(
      title: "Grammar Core",
      icon: Icons.gavel_rounded,
      objective:
          "Identify and choose the correct form to complete the sentence. Mastering structural rules ensures your English is accurate and easily understood.",
      rules: ["Identify errors", "Choose the correction", "Master the rules"],
      actionText: "Fix Structure",
      tip:
          "Read the sentence out loud in your head! Often, you can 'hear' if a rule is broken.",
    ),
    GameSubtype.sentenceCorrection: GameBriefing(
      title: "Error Auditor",
      icon: Icons.spellcheck_rounded,
      objective:
          "Scan the text for grammatical errors, apply the correct fix, then type the corrected sentence to lock it in. Mastering structural rules ensures your English is accurate and easily understood.",
      rules: ["Find the glitch", "Apply the fix", "Type to confirm answer"],
      actionText: "Audit Text",
      tip:
          "Focus on subject-verb agreement first—it's the most common source of errors!",
    ),
    GameSubtype.wordReorder: GameBriefing(
      title: "Sentence Builder",
      icon: Icons.reorder_rounded,
      objective:
          "First, tap the words to build a natural-sounding English sentence. Once you get it right, type it out to lock it into your muscle memory!",
      rules: [
        "Tap words to build",
        "No changing after check",
        "Type the exact sentence",
      ],
      actionText: "Start Building",
      tip:
          "Look for capital letters to find the first word, and punctuation for the last!",
    ),
    GameSubtype.tenseMastery: GameBriefing(
      title: "Tense Mastery",
      icon: Icons.history_toggle_off_rounded,
      objective:
          "Select or place verbs in their correct chronological tenses. Mastering structural rules ensures your English is accurate and easily understood.",
      rules: [
        "Check for time markers",
        "Identify frequency",
        "Achieve 100% accuracy",
      ],
      actionText: "Master Tenses",
      tip:
          "Look for 'Signal Words'! 'Since' often needs Perfect, while 'Usually' needs Present.",
    ),
    GameSubtype.partsOfSpeech: GameBriefing(
      title: "Lexical Anatomy",
      icon: Icons.category_rounded,
      objective:
          "Identify and label the correct parts of speech in the sentence. Mastering structural rules ensures your English is accurate and easily understood.",
      rules: [
        "Analyze word function",
        "Categorize correctly",
        "Build structure",
      ],
      actionText: "Identify Role",
      tip:
          "If it's an action, it's a verb. If it's a person/place/thing, it's a noun.",
    ),
    GameSubtype.subjectVerbAgreement: GameBriefing(
      title: "Subject-Verb Agreement",
      icon: Icons.sync_rounded,
      objective:
          "Choose the correct verb to match the subject. Correct agreement makes your sentences clear and natural.",
      rules: [
        "Identify the subject",
        "Check singular vs plural",
        "Select the matching verb",
      ],
      actionText: "Match the Verb",
      tip: "Watch out for words that sit between the subject and the verb!",
    ),
    GameSubtype.voiceSwap: GameBriefing(
      title: "Voice Swap",
      icon: Icons.swap_horiz_rounded,
      objective:
          "Switch between Active and Passive voice without changing the meaning, then type the structure to confirm. Mastering structural rules ensures your English is accurate and easily understood.",
      rules: [
        "Identify the agent",
        "Change the verb form",
        "Type the sentence to confirm",
      ],
      actionText: "Swap Voice",
      tip:
          "In Passive voice, the object becomes the star! Use 'by [someone]' only if needed.",
    ),
    GameSubtype.questionFormatter: GameBriefing(
      title: "Question Formatter",
      icon: Icons.help_outline_rounded,
      objective:
          "Master the art of asking questions. Spin the crank to reveal the options, find the one that correctly flips the sentence, and type the final question to lock it in.",
      rules: [
        "Read the statement",
        "Spin to reveal options",
        "Find the perfect question",
      ],
      actionText: "Start Formatting",
      tip:
          "Pay attention to the helping verb! If the sentence uses 'is' or 'can', the question usually starts with it.",
    ),
    GameSubtype.articleInsertion: GameBriefing(
      title: "Article Orb",
      icon: Icons.bubble_chart_rounded,
      objective:
          "Insert the correct article to complete the sentence structure and specify the noun. Mastering structural rules ensures your English is accurate and easily understood.",
      rules: [
        "Read the sentence context",
        "Check if noun is specific",
        "Pop matching article orb",
      ],
      actionText: "Pop Orb",
      tip:
          "Use 'the' for specific items, 'a/an' for general ones, and listen for vowel sounds!",
    ),
    GameSubtype.modifierPlacement: GameBriefing(
      title: "Modifier Map",
      icon: Icons.location_on_rounded,
      objective:
          "Place modifiers in the correct position to clarify the sentence. Mastering structural rules ensures your English is accurate and easily understood.",
      rules: [
        "Avoid dangling modifiers",
        "Link to target word",
        "Clear the meaning",
      ],
      actionText: "Map Modifiers",
      tip:
          "Place the modifier as close as possible to the word it's describing!",
    ),
    GameSubtype.modalsSelection: GameBriefing(
      title: "Modal Matrix",
      icon: Icons.grid_view_rounded,
      objective:
          "Select the modal verb that best fits the sentence's context. Mastering structural rules ensures your English is accurate and easily understood.",
      rules: [
        "Analyze the mood",
        "Check for permission/duty",
        "Match the strength",
      ],
      actionText: "Select Modal",
      tip:
          "'Must' is for strong obligation, while 'Should' is for friendly advice.",
    ),
    GameSubtype.prepositionChoice: GameBriefing(
      title: "Position Pro",
      icon: Icons.directions_rounded,
      objective:
          "Choose the correct preposition to complete each sentence accurately.",
      rules: [
        "Read the sentence clue",
        "Tap or trace to the matching preposition",
        "Confirm your answer to finish the sentence",
      ],
      actionText: "Start Practice",
      tip:
          "Use 'In' for enclosed spaces, 'On' for surfaces, and 'At' for specific points.",
    ),
    GameSubtype.pronounResolution: GameBriefing(
      title: "Pronoun Match",
      icon: Icons.person_search_rounded,
      objective:
          "Words like 'he', 'she', or 'it' refer back to someone or something. Point to the matching word, then type it to confirm your answer.",
      rules: [
        "Read the sentence carefully",
        "Point to the matching word",
        "Type the word to confirm",
      ],
      actionText: "Start Playing",
      tip:
          "If you're not sure, try swapping the words! If 'the dog' fits perfectly where 'it' was, you've found your match.",
    ),
    GameSubtype.punctuationMastery: GameBriefing(
      title: "Punctuation Mastery",
      icon: Icons.short_text_rounded,
      objective:
          "Place commas, periods, question marks, and other punctuation marks in the correct locations to make each sentence clear and accurate.",
      rules: [
        "Separate list items",
        "Connect related ideas",
        "Add terminal punctuation",
      ],
      actionText: "Place Punctuation",
      tip: "Use a comma before 'and' in lists or between independent clauses!",
    ),
    GameSubtype.relativeClauses: GameBriefing(
      title: "Relative Rail",
      icon: Icons.linear_scale_rounded,
      objective:
          "Use relative pronouns (who, which, that) to connect the clauses. Mastering structural rules ensures your English is accurate and easily understood.",
      rules: ["Identify the noun", "Choose the pronoun", "Link the detail"],
      actionText: "Link Relative",
      tip: "Use 'Who' for people and 'Which' or 'That' for things and animals.",
    ),
    GameSubtype.conditionals: GameBriefing(
      title: "If-Logic",
      icon: Icons.alt_route_rounded,
      objective:
          "Complete the conditional sentence and type the final structure to lock it in. Mastering structural rules ensures your English is accurate and easily understood.",
      rules: [
        "Identify the condition",
        "Match the tense sequence",
        "Type the clause to confirm",
      ],
      actionText: "Solve Logic",
      tip:
          "In 'Second Conditional' (imaginary), use 'If I WERE' even for singular subjects!",
    ),
    GameSubtype.conjunctions: GameBriefing(
      title: "Logic Junction",
      icon: Icons.join_inner_rounded,
      objective:
          "Select the correct conjunction to bridge the thoughts. Mastering structural rules ensures your English is accurate and easily understood.",
      rules: [
        "Compare/Contrast ideas",
        "Identify cause/effect",
        "Connect the flow",
      ],
      actionText: "Join Junction",
      tip: "Remember 'FANBOYS': For, And, Nor, But, Or, Yet, So!",
    ),
    GameSubtype.directIndirectSpeech: GameBriefing(
      title: "Speech Shift",
      icon: Icons.forum_rounded,
      objective:
          "Convert direct quotes into reported speech with correct tenses, then type the final sentence to verify. Mastering structural rules ensures your English is accurate and easily understood.",
      rules: [
        "Shift tenses backward",
        "Update time markers",
        "Type the sentence to confirm",
      ],
      actionText: "Report Speech",
      tip:
          "'Present' becomes 'Past'! If someone said 'I am here', report 'they were there'.",
    ),

    // 6. Vocabulary
    GameSubtype.flashcards: GameBriefing(
      title: "Vocabulary Flashcards",
      icon: Icons.style_rounded,
      objective:
          "Test your word recall in two quick steps: pair the word with its natural partner, then pick the missing word to complete the sentence.",
      rules: [
        "Match the word with its natural pair (collocation)",
        "Pick the correct word to finish the sentence",
        "Answer before the 5-second timer runs out to save your lives",
      ],
      actionText: "Start Challenge",
      tip:
          "Tip: Go with what sounds natural—native speakers rely on everyday word pairings.",
    ),
    GameSubtype.synonymSearch: GameBriefing(
      title: "Synonym Search",
      icon: Icons.compare_arrows_rounded,
      objective:
          "Read the sentence and find a word with a similar meaning. Connect the letters in the grid before time runs out.",
      rules: [
        "Read the given word and sentence",
        "Slide or tap connected letters to spell a matching word",
        "Watch out for similar-looking wrong words in the grid",
      ],
      actionText: "Start Search",
      tip:
          "Tip: Count the blank spaces in the sentence, or tap Hint to highlight the first two letters.",
    ),
    GameSubtype.antonymSearch: GameBriefing(
      title: "Antonym Search",
      icon: Icons.compare_arrows_rounded,
      objective:
          "Clear every opposite word pair on the board before the timer runs out. Fast streaks build your combo multiplier!",
      rules: [
        "Scan the 6-word board",
        "Tap a word and its exact opposite",
        "Clear all pairs before time runs out",
      ],
      actionText: "Start Match Blitz",
      tip:
          "Watch out for close words—opposites reverse the meaning completely, like 'generous' and 'stingy'.",
    ),
    GameSubtype.contextClues: GameBriefing(
      title: "Context Clues",
      icon: Icons.find_in_page_rounded,
      objective:
          "Read the sentence carefully, spot the surrounding clues, and spell the plain-English meaning of the highlighted word before time runs out.",
      rules: [
        "Spot the target word in real context",
        "Use nearby clues to figure out its meaning",
        "Tap tiles in the rack and lock your answer",
      ],
      actionText: "Start Decoding",
      tip:
          "Watch for contrast words like 'but', restatements after commas, or concrete examples nearby!",
    ),
    GameSubtype.phrasalVerbs: GameBriefing(
      title: "Phrasal Verbs",
      icon: Icons.call_split_rounded,
      objective:
          "Read the everyday situation, snap the matching particle onto the verb socket before time runs out, and nail the quick twin check.",
      rules: [
        "Check the clue and sentence",
        "Drag or tap the right particle",
        "Pass the quick twin flip",
      ],
      actionText: "Start Round",
      tip:
          "One small particle flips everything! 'Put on' means wear, while 'put off' means delay — and pronouns like 'it' sit right in the middle.",
    ),
    GameSubtype.idioms: GameBriefing(
      title: "Idioms",
      icon: Icons.forum_rounded,
      objective:
          "Swipe left to skip idioms that don't fit, swipe right to choose the match, and finish with a timed recall.",
      rules: [
        "Read the situation clue",
        "Swipe left to skip, right to choose",
        "Type the final idiom from memory",
      ],
      actionText: "Start Round",
      tip:
          "Don't translate word-for-word — think about what the speaker means in the situation.",
    ),
    GameSubtype.topicVocab: GameBriefing(
      title: "Word Groups",
      icon: Icons.hub_rounded,
      objective:
          "Find words that belong together and group them by topic. Learning words in groups makes them much easier to remember and use when speaking.",
      rules: [
        "Look at the words on the screen",
        "Tap 3 words that belong to the same topic",
        "Tap 'Group Words' to connect them",
      ],
      actionText: "Start Playing",
      tip:
          "Helpful tip: Think about how you use each word in real life or daily conversation.",
    ),
    GameSubtype.wordFormation: GameBriefing(
      title: "Word Morph",
      icon: Icons.explore_rounded,
      objective:
          "Transform root words into nouns, adjectives, adverbs, or opposites to complete sentences. Launch the morph pad in the correct direction to fit the grammatical context.",
      rules: [
        "Read the sentence context and grammatical clue",
        "Launch North ⬆️ for Noun, East ➡️ for Adjective, South ⬇️ for Adverb, West ⬅️ for Opposite",
        "Lock in your answer to complete the sentence",
      ],
      actionText: "Launch Morph",
      tip:
          "Check what role is missing in the blank: a noun naming something, an adjective describing it, an adverb showing how, or an opposite meaning!",
    ),
    GameSubtype.prefixSuffix: GameBriefing(
      title: "Morpheme Precision Slicer",
      icon: Icons.content_cut_rounded,
      objective:
          "A few tiny letters can completely flip a word's meaning. Rotate the dial in Learn, crack the combination in Practice, and slice morpheme seams with laser precision in Mastery!",
      rules: [
        "Read the target meaning clue",
        "Identify the prefix or suffix boundary",
        "Slice the morpheme seam before time expires",
      ],
      actionText: "Start Precision Slicing",
      tip:
          "If the target meaning says 'again', look for 're-'. If it says 'without', look for '-less'.",
    ),
    GameSubtype.collocations: GameBriefing(
      title: "Word Pairs",
      icon: Icons.join_inner_rounded,
      objective:
          "Match two everyday word pairs to complete both sentences before time runs out.",
      rules: [
        "Read the highlighted sentence",
        "Tap two words that belong together",
        "Finish both sentences to keep your streak",
      ],
      actionText: "Start",
      tip:
          "Avoid translating word for word. Pick the words that sound right together in everyday speech.",
    ),
    GameSubtype.contextualUsage: GameBriefing(
      title: "Contextual Usage",
      icon: Icons.auto_stories_rounded,
      objective:
          "Read each real-world sentence and swipe it toward the word that naturally fits the situation before the timer runs out.",
      rules: [
        "Read the context clue in the card",
        "Swipe left or right to match the word",
        "Clear both cards to grow your streak",
      ],
      actionText: "Start Swipe",
      tip:
          "Watch what the word affects—people, objects, schedules, or style—to pick the natural match fast!",
    ),

    // 7. Accent
    GameSubtype.intonationMimic: GameBriefing(
      title: "Intonation Mimic",
      icon: Icons.waves_rounded,
      objective:
          "Listen to the sentence and identify its pitch pattern to master the natural melody of the language Mastering pronunciation ensures your spoken English sounds clear and natural.",
      rules: [
        "Listen to the sentence",
        "Analyze pitch direction",
        "Choose correct intonation",
      ],
      actionText: "Start Mimicking",
      tip:
          "Questions often rise at the end, while statements usually fall. Listen closely to the final word!",
    ),
    GameSubtype.syllableStress: GameBriefing(
      title: "Stress Spotter",
      icon: Icons.priority_high_rounded,
      objective:
          "Identify the stressed syllable in the spoken word by tapping the correct drum pad. Mastering pronunciation ensures your spoken English sounds clear and natural.",
      rules: [
        "Listen for the loud part",
        "Check the length",
        "Select the stressed part",
      ],
      actionText: "Find Stress",
      tip: "The stressed part of a word is always louder and slightly longer.",
    ),

    GameSubtype.vowelDistinction: GameBriefing(
      title: "Vowel Distinction",
      icon: Icons.tune_rounded,
      objective:
          "Vowels can be tricky! Listen to the native speaker, slide the fader to pick the right sound, and then say the word out loud to confirm it.",
      rules: [
        "Listen to the word carefully",
        "Slide to match the vowel",
        "Speak out loud to confirm",
      ],
      actionText: "Start Playing",
      tip:
          "Don't just listen—pay attention to the mouth shape in the chart! It'll help you pronounce it perfectly.",
    ),

    GameSubtype.speedVariance: GameBriefing(
      title: "Speed Variance",
      icon: Icons.speed_rounded,
      objective:
          "Listen carefully and identify the speaking speed of the phrase. Mastering pronunciation ensures your spoken English sounds clear and natural.",
      rules: [
        "Listen to the phrase",
        "Analyze the tempo",
        "Select the correct speed",
      ],
      actionText: "Identify Speed",
      tip:
          "Pay attention to whether the speaker is rushing or speaking carefully to emphasize a point!",
    ),
    GameSubtype.dialectDrill: GameBriefing(
      title: "Dialect Drill",
      icon: Icons.public_rounded,
      objective:
          "English sounds different depending on where you are in the world! Let's train your ears to pick up on those regional differences.",
      rules: [
        "Listen to the speaker",
        "Notice the accent",
        "Match them to the map",
      ],
      actionText: "Start Drill",
      tip:
          "Pay attention to the vowels! American English often flattens them, while British English rounds them out.",
    ),
    GameSubtype.connectedSpeech: GameBriefing(
      title: "Connected Speech",
      icon: Icons.settings_input_composite_rounded,
      objective:
          "Listen closely to how the words connect, choose the correct sound change, then speak the phrase aloud to confirm. Mastering pronunciation ensures your spoken English sounds clear and natural.",
      rules: [
        "Listen to the linked words",
        "Select the rule that applies",
        "Speak to confirm your answer",
      ],
      actionText: "Connect Words",
      tip:
          "Try saying the words fast yourself! If you force every single letter, it feels unnatural. Real speech takes shortcuts.",
    ),
    // 8. Roleplay
    GameSubtype.branchingDialogue: GameBriefing(
      title: "Social Simulator",
      icon: Icons.forum_rounded,
      objective:
          "Tap an answer or drag the decision probe to select the most natural, context-appropriate conversational response. Mastering situational responses ensures you can navigate social interactions with confidence.",
      rules: ["Analyze the scene", "Select your response", "Speak to confirm"],
      actionText: "Enter Simulation",
      tip:
          "Pay attention to the subtle social cues! Being polite and direct often opens the right doors.",
    ),
    GameSubtype.situationalResponse: GameBriefing(
      title: "Reflex Responder",
      icon: Icons.flash_on_rounded,
      objective:
          "Choose the most appropriate and polite social response for the scenario. Mastering situational responses ensures you can navigate social interactions with confidence.",
      rules: [
        "Match social tone",
        "Be polite/direct",
        "Navigate social nuances",
      ],
      actionText: "Respond Now",
      tip: "Use expressions like 'I would appreciate it' or 'Would you mind'!",
    ),
    GameSubtype.jobInterview: GameBriefing(
      title: "Career Closer",
      icon: Icons.business_center_rounded,
      objective:
          "Choose professional responses to nail your high-stakes job interview. Mastering situational responses ensures you can navigate social interactions with confidence.",
      rules: ["Be professional", "Select the best answer", "Speak to confirm"],
      actionText: "Start Interview",
      tip:
          "Frame replies to show how your experience solves their business needs.",
    ),
    GameSubtype.medicalConsult: GameBriefing(
      title: "Health Liaison",
      icon: Icons.medical_services_rounded,
      objective:
          "Review the patient's symptoms carefully, examine the affected areas, and select the correct medical diagnosis.",
      rules: [
        "Listen carefully to symptoms",
        "Scan the body to locate findings",
        "Select the matching diagnosis",
      ],
      actionText: "Start Consult",
      tip:
          "Look for specific symptom descriptors like throbbing, sharp pain, or swelling.",
    ),
    GameSubtype.gourmetOrder: GameBriefing(
      title: "Order Master",
      icon: Icons.restaurant_rounded,
      objective:
          "Order food, request custom adjustments, and settle restaurant bills. Mastering situational responses ensures you can navigate social interactions with confidence.",
      rules: [
        "Be highly polite",
        "Check details carefully",
        "Communicate clearly",
      ],
      actionText: "Place Order",
      tip:
          "Using 'Could I get...' is the preferred way to place polite orders.",
    ),
    GameSubtype.travelDesk: GameBriefing(
      title: "Global Traveler",
      icon: Icons.flight_takeoff_rounded,
      objective:
          "Manage check-ins, navigate directions, and handle hotel booking requests. Mastering situational responses ensures you can navigate social interactions with confidence.",
      rules: ["Check travel tickets", "Follow directions", "Ask for support"],
      actionText: "Start Journey",
      tip: "Confirm directions by repeating them back to check understanding.",
    ),
    GameSubtype.conflictResolver: GameBriefing(
      title: "Peace Maker",
      icon: Icons.handshake_rounded,
      objective:
          "Resolve conversational arguments and misunderstandings using tactful words. Mastering situational responses ensures you can navigate social interactions with confidence.",
      rules: [
        "Use 'I' statements",
        "Acknowledge feelings",
        "Find middle ground",
      ],
      actionText: "Resolve Conflict",
      tip: "De-escalate early by validating their perspective before replying.",
    ),
    GameSubtype.elevatorPitch: GameBriefing(
      title: "Pitch Perfect",
      icon: Icons.rocket_launch_rounded,
      objective:
          "Deliver a compelling, high-impact business message in 30 seconds. Mastering situational responses ensures you can navigate social interactions with confidence.",
      rules: ["Be concise", "High emotional impact", "Deliver with confidence"],
      actionText: "Start Pitch",
      tip: "Lead with a massive hook that frames a relatable daily problem.",
    ),
    GameSubtype.socialSpark: GameBriefing(
      title: "Charisma Core",
      icon: Icons.celebration_rounded,
      objective:
          "Initiate and sustain engaging small talk with new acquaintances. Mastering situational responses ensures you can navigate social interactions with confidence.",
      rules: [
        "Ask open questions",
        "Show high interest",
        "Keep the tone light",
      ],
      actionText: "Spark Talk",
      tip: "Ask 'what' or 'how' to keep the conversational partner sharing.",
    ),
    GameSubtype.emergencyHub: GameBriefing(
      title: "Emergency Voice",
      icon: Icons.emergency_share_rounded,
      objective:
          "Relay critical information clearly and calmly during emergency situations. Clear, direct communication ensures fast and accurate response.",
      rules: [
        "Stay calm and speak clearly",
        "State the location and issue",
        "Transmit the required override",
      ],
      actionText: "Help Now",
      tip:
          "Take a breath and speak at a steady pace. Clear phrases prevent confusion.",
    ),
    // 9. Elite Mastery
    GameSubtype.storyBuilder: GameBriefing(
      title: "Story Builder",
      icon: Icons.auto_stories_rounded,
      objective:
          "Stitch scrambled story cards into one smooth narrative under the clock, then read your finished story aloud. Mastering flow and transitions makes your everyday and workplace English clear and natural.",
      rules: [
        "Spot the opening scene first",
        "Follow pronouns and time clues",
        "Lock your story and read it aloud",
      ],
      actionText: "Build Story",
      tip:
          "Watch how nouns turn into pronouns (like 'the kettle' -> 'it') and check time cues before locking!",
    ),

    GameSubtype.accentShadowing: GameBriefing(
      title: "Accent Shadowing",
      icon: Icons.record_voice_over_rounded,
      objective:
          "Listen to natural speech and repeat each phrase at a steady pace. Practicing rhythm and connected words helps your English sound smooth and clear.",
      rules: [
        "Listen to the example phrase",
        "Repeat it out loud at a natural pace",
        "Get several right in a row for bonus points",
      ],
      actionText: "Start Speaking",
      tip:
          "Don't pause between every word — keep speaking smoothly and let small words stay light.",
    ),
  };

  static const _handwritingBriefing = GameBriefing(
    title: "Chalkboard Writing",
    icon: Icons.draw_rounded,
    objective:
        "Pick up your chalk and practice drawing lines, shapes, and letters right on the chalkboard slate.",
    rules: [
      "Tap Demo to watch how each stroke is drawn step by step",
      "Turn on Trace to follow the dotted lines, or practice on your own",
      "Tap Check My Answer when ready, or use the duster to try again",
    ],
    actionText: "Let's Write",
    tip:
        "Take your time. Drawing strokes from top to bottom and left to right makes writing so much easier!",
  );

  static GameBriefing getDefaultBriefing(String title) {
    return GameBriefing(
      title: title,
      icon: Icons.extension_rounded,
      objective:
          "Complete the challenge to earn rewards and master your skills!",
      rules: [
        "Complete the mission",
        "2 Strikes (Mistakes Re-queued)",
        "Achieve 100% Mastery",
      ],
      actionText: "Start Quest",
      tip:
          "Stay focused and listen to your buddy! They have the answers you need.",
    );
  }
}
