import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/user_preferences_sync.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Available human-like voice presets for speech synthesis across the application.
enum TtsVoicePreset {
  friendlyTeacher(
    'friendly_teacher',
    'Friendly Teacher',
    'Warm, cheerful & encouraging guide for foundational phonics and natural accent training',
    Icons.school_rounded,
    isPremium: false,
  ),
  clearGuide(
    'clear_guide',
    'Clear Guide',
    'Natural, crisp American pronunciation for clear learning',
    Icons.record_voice_over_rounded,
    isPremium: false,
  ),
  britishAccent(
    'british_accent',
    'British Accent',
    'Refined UK English for IELTS & international study',
    Icons.travel_explore_rounded,
    isPremium: false,
  ),
  australianAccent(
    'australian_accent',
    'Australian Accent',
    'Natural Aussie English pronunciation for global mastery',
    Icons.terrain_rounded,
    isPremium: false,
  ),
  indianEnglish(
    'indian_english',
    'Indian English',
    'Clear South Asian English pronunciation & intonation',
    Icons.translate_rounded,
    isPremium: false,
  ),
  systemDefault(
    'system_default',
    'Device Default',
    'Use device system accessibility voice engine',
    Icons.settings_voice_rounded,
    isPremium: false,
  );

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isPremium;

  const TtsVoicePreset(
    this.id,
    this.title,
    this.subtitle,
    this.icon, {
    this.isPremium = false,
  });

  static TtsVoicePreset fromId(String? id) {
    return TtsVoicePreset.values.firstWhere(
      (e) => e.id == id,
      orElse: () => TtsVoicePreset.clearGuide,
    );
  }
}

/// Centralized utility managing high-fidelity voice resolution, engine calibration,
/// and user preference persistence across all learning modules.
class TtsVoiceHelper {
  TtsVoiceHelper._();

  static const String prefsKeyVoicePreset = 'tts_voice_preset';
  static const String prefsKeySpeedMultiplier = 'tts_speed_multiplier';
  static const String prefsKeySlowPracticeMode = 'tts_slow_practice_mode';

  static const double defaultSpeechRate = 0.44;
  static const double minSpeedMultiplier = 0.5;
  static const double maxSpeedMultiplier = 1.5;
  static const double defaultSpeedMultiplier = 1.0;
  static const double slowPracticeMultiplier = 0.65;

  static TtsVoicePreset? _cachedPreset;
  static double _cachedSpeedMultiplier = defaultSpeedMultiplier;
  static bool _cachedSlowPracticeMode = false;
  static bool _studioLoaded = false;
  static bool? _sessionPremiumHint;

  /// Updates an optional premium hint for contexts without a logged-in [AuthBloc]
  /// (such as isolated widget tests passing an explicit `isPremium` parameter).
  static void syncPremiumStatusHint(bool? isPremium) {
    _sessionPremiumHint = isPremium;
  }

  static bool _resolveCurrentUserPremium() {
    try {
      if (di.sl.isRegistered<AuthBloc>()) {
        final user = di.sl<AuthBloc>().state.user;
        if (user != null) {
          return user.isPremium;
        }
      }
    } catch (_) {}
    return _sessionPremiumHint ?? false;
  }

  /// Invalidates the in-memory cached preset (forces re-reading from SharedPreferences).
  static void invalidatePresetCache() {
    _cachedPreset = null;
  }

  /// Resets in-memory Pro Voice Studio speed and slow-mode caches.
  static void invalidateVoiceStudioCache() {
    _cachedSpeedMultiplier = defaultSpeedMultiplier;
    _cachedSlowPracticeMode = false;
    _studioLoaded = false;
    _sessionPremiumHint = null;
  }

  /// Pre-loads Pro Voice Studio speed and slow-mode settings from disk into memory.
  static Future<void> loadVoiceStudioSettings({bool force = false}) async {
    if (!force && _studioLoaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedSpeed =
          prefs.getDouble(prefsKeySpeedMultiplier) ?? defaultSpeedMultiplier;
      _cachedSpeedMultiplier = _normalizeMultiplier(savedSpeed);
      _cachedSlowPracticeMode =
          prefs.getBool(prefsKeySlowPracticeMode) ?? false;
      _studioLoaded = true;
    } catch (_) {
      _cachedSpeedMultiplier = defaultSpeedMultiplier;
      _cachedSlowPracticeMode = false;
      _studioLoaded = true;
    }
  }

  static double _normalizeMultiplier(double value) {
    final clamped = value.clamp(minSpeedMultiplier, maxSpeedMultiplier);
    return (clamped * 20).round() / 20.0;
  }

  /// Synchronous raw speed multiplier currently cached in memory (`0.5..1.5`).
  static double get speedMultiplierCached => _cachedSpeedMultiplier;

  /// Synchronous raw Slow Practice Mode toggle currently cached in memory.
  static bool get slowPracticeModeCached => _cachedSlowPracticeMode;

  /// Retrieves the persisted Pro speed multiplier, falling back to `1.0` for
  /// free accounts.
  static Future<double> getSavedSpeedMultiplier({
    bool? isPremium,
    bool force = false,
  }) async {
    await loadVoiceStudioSettings(force: force);
    final premium = isPremium ?? _resolveCurrentUserPremium();
    return premium ? _cachedSpeedMultiplier : defaultSpeedMultiplier;
  }

  /// Persists the custom speech speed multiplier (`0.5..1.5`) and syncs cache.
  static Future<void> saveSpeedMultiplier(double multiplier) async {
    final normalized = _normalizeMultiplier(multiplier);
    _cachedSpeedMultiplier = normalized;
    _studioLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(prefsKeySpeedMultiplier, normalized);
    } catch (e) {
      if (di.sl.isRegistered<AppLogger>()) {
        di.sl<AppLogger>().warning(
          'TtsVoiceHelper: Failed to persist speed multiplier: $e',
          tag: 'TTS',
        );
      }
    }
  }

  /// Retrieves whether Slow Practice Mode is persisted and active for a Pro user.
  static Future<bool> isSlowPracticeMode({
    bool? isPremium,
    bool force = false,
  }) async {
    await loadVoiceStudioSettings(force: force);
    final premium = isPremium ?? _resolveCurrentUserPremium();
    return premium && _cachedSlowPracticeMode;
  }

  /// Persists the Slow Practice Mode preference and updates memory cache.
  static Future<void> saveSlowPracticeMode(bool enabled) async {
    _cachedSlowPracticeMode = enabled;
    _studioLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefsKeySlowPracticeMode, enabled);
    } catch (e) {
      if (di.sl.isRegistered<AppLogger>()) {
        di.sl<AppLogger>().warning(
          'TtsVoiceHelper: Failed to persist slow practice mode: $e',
          tag: 'TTS',
        );
      }
    }
  }

  /// Effective playback multiplier accounting for Pro gating and Slow Mode.
  static double getEffectiveSpeedMultiplier({bool? isPremium}) {
    final premium = isPremium ?? _resolveCurrentUserPremium();
    if (!premium) return defaultSpeedMultiplier;
    if (_cachedSlowPracticeMode) return slowPracticeMultiplier;
    return _cachedSpeedMultiplier.clamp(
      minSpeedMultiplier,
      maxSpeedMultiplier,
    );
  }

  /// Effective native `flutter_tts` rate using [defaultSpeechRate] scaled by
  /// Pro Voice Studio speed or Slow Practice Mode.
  static double resolveEffectiveRate({bool? isPremium}) {
    return (defaultSpeechRate *
            getEffectiveSpeedMultiplier(isPremium: isPremium))
        .clamp(0.18, 0.95);
  }

  /// Scales an explicit baseline rate (such as `SoundService.playTts` default)
  /// proportionally to active Pro Voice Studio settings, returning [baseRate]
  /// unchanged when at default `1.0x`.
  static double scaleExplicitRate(double baseRate, {bool? isPremium}) {
    final mult = getEffectiveSpeedMultiplier(isPremium: isPremium);
    if (mult == defaultSpeedMultiplier) return baseRate;
    return (baseRate * mult).clamp(0.18, 0.95);
  }

  /// Retrieves the saved voice preset or defaults to [TtsVoicePreset.clearGuide].
  /// Utilizes an in-memory cached preset to eliminate asynchronous disk I/O
  /// and SharedPreferences serialization delays before speech synthesis.
  static Future<TtsVoicePreset> getSavedPreset({bool force = false}) async {
    if (!force && _cachedPreset != null) {
      return _cachedPreset!;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(prefsKeyVoicePreset);
      final preset = TtsVoicePreset.fromId(id);

      _cachedPreset = preset;
      return preset;
    } catch (e) {
      _cachedPreset = TtsVoicePreset.clearGuide;
      return TtsVoicePreset.clearGuide;
    }
  }

  /// Persists the selected voice preset to local storage and updates the in-memory cache.
  static Future<void> savePreset(
    TtsVoicePreset preset, {
    bool syncRemote = true,
  }) async {
    _cachedPreset = preset;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefsKeyVoicePreset, preset.id);
    } catch (e) {
      di.sl<AppLogger>().warning(
        'TtsVoiceHelper: Failed to persist voice preset: $e',
        tag: 'TTS',
      );
    }
    if (syncRemote) {
      UserPreferencesSync.syncIncrementalChange(ttsVoicePreset: preset.id);
    }
  }

  static List<dynamic>? _cachedVoices;

  /// Invalidates the in-memory voices cache (e.g., when the app resumes after user installs a new TTS engine).
  static void invalidateVoiceCache() {
    _cachedVoices = null;
  }

  /// Warm up and cache available voices in memory to remove preview tap delay.
  static Future<void> warmUpVoices(FlutterTts tts, {bool force = false}) async {
    if (!force && _cachedVoices != null) return;
    try {
      final dynamic raw = await tts.getVoices;
      if (raw is List && raw.isNotEmpty) {
        _cachedVoices = raw;
      }
    } catch (_) {}
  }

  /// Resolves the canonical BCP-47 language locale for a given [preset].
  static String resolveLocaleForPreset(
    TtsVoicePreset preset, [
    String? explicitLocale,
  ]) {
    if (explicitLocale != null && explicitLocale.trim().isNotEmpty) {
      return explicitLocale.trim();
    }
    return switch (preset) {
      TtsVoicePreset.britishAccent => 'en-GB',
      TtsVoicePreset.australianAccent => 'en-AU',
      TtsVoicePreset.indianEnglish => 'en-IN',
      _ => 'en-US',
    };
  }

  /// Configures a [FlutterTts] instance with optimal high-fidelity on-device voices,
  /// natural human speaking rates, and pleasant pitches.
  static Future<void> applyPresetToTts(
    FlutterTts tts, {
    required TtsVoicePreset preset,
    String? explicitLocale,
  }) async {
    try {
      // 0. Low-latency Queue Mode & iOS Audio Category
      try {
        await tts.setQueueMode(1); // QUEUE_FLUSH: immediate playback without queuing lag
      } catch (_) {}

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        try {
          await tts.setIosAudioCategory(
            IosTextToSpeechAudioCategory.ambientSolo,
            [
              IosTextToSpeechAudioCategoryOptions.allowBluetooth,
              IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
              IosTextToSpeechAudioCategoryOptions.mixWithOthers,
            ],
            IosTextToSpeechAudioMode.voicePrompt,
          );
        } catch (_) {}
      }

      // 1. Set Language Locale
      final targetLocale = resolveLocaleForPreset(preset, explicitLocale);
      await tts.setLanguage(targetLocale);

      // 2. Cadence and Pitch Calibration
      await tts.setSpeechRate(resolveEffectiveRate());
      await tts.setPitch(1.0);

      await tts.setVolume(1.0);
      await tts.awaitSpeakCompletion(true);

      // 3. Voice Search & Resolution
      if (preset != TtsVoicePreset.systemDefault) {
        if (_cachedVoices == null) {
          try {
            final dynamic raw = await tts.getVoices;
            if (raw is List) {
              _cachedVoices = raw;
            }
          } catch (_) {}
        }
        final dynamic rawVoices = _cachedVoices;
        if (rawVoices is List && rawVoices.isNotEmpty) {
          final selectedVoice = _resolveVoice(rawVoices, preset, targetLocale);
          if (selectedVoice != null) {
            await tts.setVoice(selectedVoice);
          }
        }
      } else {
        try {
          await tts.clearVoice();
        } catch (_) {
          try {
            final dynamic defaultVoice = await tts.getDefaultVoice;
            if (defaultVoice is Map) {
              final Map<String, String> mapped = {};
              defaultVoice.forEach(
                (k, v) => mapped[k.toString()] = v.toString(),
              );
              await tts.setVoice(mapped);
            }
          } catch (_) {}
        }
      }
    } catch (e) {
      di.sl<AppLogger>().warning(
        'TtsVoiceHelper: Failed to calibrate TTS voice preset, using defaults: $e',
        tag: 'TTS',
      );
    }
  }

  /// Maps available device voices to the selected human-like preset.
  static Map<String, String>? _resolveVoice(
    List<dynamic> voices,
    TtsVoicePreset preset,
    String targetLocale,
  ) {
    final List<Map<String, String>> voiceList = [];
    for (final v in voices) {
      if (v is Map) {
        final name = (v['name'] ?? '').toString();
        final locale = (v['locale'] ?? '').toString();
        if (name.isNotEmpty) {
          voiceList.add({'name': name, 'locale': locale});
        }
      }
    }

    if (voiceList.isEmpty) return null;

    final langPrefix = targetLocale.toLowerCase().replaceAll('_', '-');

    // Filter to target language voices first
    final matchingLocaleVoices = voiceList.where((v) {
      final loc = v['locale']?.toLowerCase().replaceAll('_', '-') ?? '';
      return loc.startsWith(langPrefix) ||
          loc.startsWith(langPrefix.split('-').first);
    }).toList();

    // If target language has no matching voice pack in the voice list, do not force
    // a mismatched language voice (e.g. an English voice reading Spanish text).
    // Returning null allows the platform TTS engine to resolve its native default.
    if (matchingLocaleVoices.isEmpty) {
      return null;
    }

    final candidatePool = matchingLocaleVoices;

    switch (preset) {
      case TtsVoicePreset.friendlyTeacher:
        // Priority 1: Google US warm female neural voices (sfg, tpf, iol)
        // Priority 2: Apple Samantha, Karen, Ava, Siri
        // Priority 3: Any natural female voice
        return candidatePool.firstWhere(
          (v) {
            final name = v['name']!.toLowerCase();
            return name.contains('sfg') || name.contains('tpf');
          },
          orElse: () => candidatePool.firstWhere((v) {
            final name = v['name']!.toLowerCase();
            return name.contains('samantha') ||
                name.contains('karen') ||
                name.contains('ava') ||
                name.contains('female');
          }, orElse: () => candidatePool.first),
        );

      case TtsVoicePreset.clearGuide:
        // Priority 1: Google US male neural voices (iol, iom)
        // Priority 2: Apple Daniel, Oliver, Aaron
        return candidatePool.firstWhere(
          (v) {
            final name = v['name']!.toLowerCase();
            return name.contains('iol') || name.contains('iom');
          },
          orElse: () => candidatePool.firstWhere((v) {
            final name = v['name']!.toLowerCase();
            return name.contains('daniel') ||
                name.contains('oliver') ||
                name.contains('aaron') ||
                name.contains('male');
          }, orElse: () => candidatePool.first),
        );

      case TtsVoicePreset.britishAccent:
        // Priority 1: Google UK voices (rjs, fis) or Apple British voices (oliver, kate, arthur)
        return candidatePool.firstWhere(
          (v) {
            final name = v['name']!.toLowerCase();
            final loc = v['locale']!.toLowerCase();
            return loc.contains('gb') &&
                (name.contains('rjs') ||
                    name.contains('fis') ||
                    name.contains('oliver') ||
                    name.contains('kate') ||
                    name.contains('arthur'));
          },
          orElse: () => candidatePool.firstWhere(
            (v) => (v['locale']?.toLowerCase().contains('gb') ?? false),
            orElse: () => candidatePool.first,
          ),
        );

      case TtsVoicePreset.australianAccent:
        // Priority 1: Google AU voices or Apple Karen/Lee/Russell
        return candidatePool.firstWhere(
          (v) {
            final name = v['name']!.toLowerCase();
            final loc = v['locale']!.toLowerCase();
            return loc.contains('au') ||
                name.contains('karen') ||
                name.contains('lee') ||
                name.contains('russell');
          },
          orElse: () => candidatePool.firstWhere(
            (v) => (v['locale']?.toLowerCase().contains('au') ?? false),
            orElse: () => candidatePool.first,
          ),
        );

      case TtsVoicePreset.indianEnglish:
        // Priority 1: Google IN voices or Apple Rishi/Isha/Sangeeta
        return candidatePool.firstWhere(
          (v) {
            final name = v['name']!.toLowerCase();
            final loc = v['locale']!.toLowerCase();
            return loc.contains('in') ||
                name.contains('rishi') ||
                name.contains('isha') ||
                name.contains('sangeeta');
          },
          orElse: () => candidatePool.firstWhere(
            (v) => (v['locale']?.toLowerCase().contains('in') ?? false),
            orElse: () => candidatePool.first,
          ),
        );

      case TtsVoicePreset.systemDefault:
        return null;
    }
  }

  static final Map<TtsVoicePreset, int> _sampleSentenceIndex = {};

  static const Map<TtsVoicePreset, List<String>> _sampleSentenceCatalog = {
    TtsVoicePreset.friendlyTeacher: [
      "Hello! Let's learn and have fun together today!",
      "Great job! Keep practicing and you will do wonderfully!",
      "Listen carefully, and repeat after me: The sun is shining bright!",
    ],
    TtsVoicePreset.clearGuide: [
      "Hello! Welcome to Vowl. Let's practice clear English pronunciation.",
      "Focus on enunciating each syllable clearly and steadily.",
      "Your pronunciation is improving with every single lesson.",
    ],
    TtsVoicePreset.britishAccent: [
      "Hello! Splendid! Welcome to Vowl. Ready for today's pronunciation lesson?",
      "Notice the crisp distinction between vowel sounds like bath and trap.",
      "Practice makes perfect. Shall we have another go at today's quest?",
    ],
    TtsVoicePreset.australianAccent: [
      "Hello! G'day! Welcome to Vowl. Ready to practice natural English pronunciation?",
      "Listen closely to the relaxed vowel sounds and upbeat intonation.",
      "Awesome work mate! You're making fantastic progress on your journey.",
    ],
    TtsVoicePreset.indianEnglish: [
      "Hello! Namaste! Welcome to Vowl. Let's master English together.",
      "Focus on standard rhythm and clear syllable stress for global communication.",
      "Wonderful effort! Consistent daily practice will build your confidence.",
    ],
    TtsVoicePreset.systemDefault: [
      "Hello! This is your device's default speech voice.",
      "This voice uses your operating system's standard text-to-speech engine.",
      "You can adjust system speech preferences in your device settings.",
    ],
  };

  /// Sample sentence for the settings audio preview, rotating through varied natural sentences.
  static String getSampleSentence(TtsVoicePreset preset) {
    final list =
        _sampleSentenceCatalog[preset] ??
        _sampleSentenceCatalog[TtsVoicePreset.clearGuide]!;
    final index = _sampleSentenceIndex[preset] ?? 0;
    final sentence = list[index % list.length];
    _sampleSentenceIndex[preset] = index + 1;
    return sentence;
  }
}
