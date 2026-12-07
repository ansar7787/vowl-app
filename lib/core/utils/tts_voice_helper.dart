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

  /// Canonical BCP-47 regional dialects for bare language codes (shared by
  /// localized onboarding intros and on-device translation speech).
  static const Map<String, String> _canonicalNonEnglishLocales = {
    'ar': 'ar-SA',
    'bn': 'bn-IN',
    'cs': 'cs-CZ',
    'da': 'da-DK',
    'de': 'de-DE',
    'el': 'el-GR',
    'es': 'es-ES',
    'fa': 'fa-IR',
    'fi': 'fi-FI',
    'fr': 'fr-FR',
    'gu': 'gu-IN',
    'he': 'he-IL',
    'hi': 'hi-IN',
    'hu': 'hu-HU',
    'id': 'id-ID',
    'it': 'it-IT',
    'iw': 'he-IL',
    'ja': 'ja-JP',
    'kn': 'kn-IN',
    'ko': 'ko-KR',
    'ml': 'ml-IN',
    'mr': 'mr-IN',
    'nb': 'nb-NO',
    'nl': 'nl-NL',
    'no': 'nb-NO',
    'pl': 'pl-PL',
    'pt': 'pt-BR',
    'ro': 'ro-RO',
    'ru': 'ru-RU',
    'sv': 'sv-SE',
    'ta': 'ta-IN',
    'te': 'te-IN',
    'th': 'th-TH',
    'tr': 'tr-TR',
    'uk': 'uk-UA',
    'ur': 'ur-PK',
    'vi': 'vi-VN',
    'zh': 'zh-CN',
  };

  /// Returns a canonical BCP-47 TTS locale tag for a non-English language code
  /// (e.g. `'hi'` -> `'hi-IN'`, `'ar'` -> `'ar-SA'`), or `null` for English
  /// or unknown bare codes.
  static String? canonicalNonEnglishLocale(String languageCode) {
    final normalized = languageCode.trim().toLowerCase().replaceAll('_', '-');
    if (normalized.isEmpty) return null;
    final base = normalized.split('-').first;
    if (base == 'en') return null;
    return _canonicalNonEnglishLocales[base];
  }

  /// Resolves the canonical BCP-47 language locale for a given [preset].
  ///
  /// When [explicitLocale] is provided:
  /// - Bare `'en'` delegates to the active English [preset] (e.g. `en-IN` or `en-GB`).
  /// - Bare non-English codes (e.g. `'ar'`, `'hi'`) expand to canonical dialects
  ///   (`'ar-SA'`, `'hi-IN'`) so translation and onboarding TTS avoid inconsistent defaults.
  /// - Region-qualified tags (e.g. `'es-ES'`, `'ar-EG'`) are preserved in normalized form.
  static String resolveLocaleForPreset(
    TtsVoicePreset preset, [
    String? explicitLocale,
  ]) {
    if (explicitLocale != null && explicitLocale.trim().isNotEmpty) {
      final normalized = explicitLocale.trim().replaceAll('_', '-');
      final parts = normalized.split('-');
      if (parts.length == 1) {
        final base = parts.first.toLowerCase();
        if (base != 'en') {
          return _canonicalNonEnglishLocales[base] ?? base;
        }
        // Bare 'en' falls through so English translation/learning honors the user's accent preset.
      } else {
        return normalized;
      }
    }
    return switch (preset) {
      TtsVoicePreset.britishAccent => 'en-GB',
      TtsVoicePreset.australianAccent => 'en-AU',
      TtsVoicePreset.indianEnglish => 'en-IN',
      _ => 'en-US',
    };
  }

  static bool _isEnglishLocale(String locale) {
    final base = locale.trim().toLowerCase().replaceAll('_', '-').split('-').first;
    return base == 'en';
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

      // 1. Resolve canonical target locale
      final targetLocale = resolveLocaleForPreset(preset, explicitLocale);
      final isEnglishTarget = _isEnglishLocale(targetLocale);

      // 2. Cadence and Pitch Calibration
      await tts.setSpeechRate(resolveEffectiveRate());
      await tts.setPitch(1.0);
      await tts.setVolume(1.0);
      await tts.awaitSpeakCompletion(true);

      // 3. Deterministic Voice Search & Safe Fallback
      Map<String, String>? selectedVoice;
      if (preset != TtsVoicePreset.systemDefault) {
        if (_cachedVoices == null || _cachedVoices!.isEmpty) {
          try {
            final dynamic raw = await tts.getVoices;
            if (raw is List && raw.isNotEmpty) {
              _cachedVoices = raw;
            }
          } catch (_) {}
        }
        final dynamic rawVoices = _cachedVoices;
        if (rawVoices is List && rawVoices.isNotEmpty) {
          selectedVoice = resolveVoice(rawVoices, preset, targetLocale);
        }
      }

      if (selectedVoice != null) {
        await tts.setLanguage(targetLocale);
        await tts.setVoice(selectedVoice);
      } else {
        // Clear any prior pinned voice before setting targetLocale so an
        // English preset never leaks onto non-English speech or OS defaults.
        await _clearVoiceSafely(tts, allowOsDefaultFallback: isEnglishTarget);
        await tts.setLanguage(targetLocale);
      }
    } catch (e) {
      di.sl<AppLogger>().warning(
        'TtsVoiceHelper: Failed to calibrate TTS voice preset, using defaults: $e',
        tag: 'TTS',
      );
    }
  }

  static Future<void> _clearVoiceSafely(
    FlutterTts tts, {
    required bool allowOsDefaultFallback,
  }) async {
    try {
      await tts.clearVoice();
      return;
    } catch (_) {}

    if (!allowOsDefaultFallback) return;

    try {
      final dynamic defaultVoice = await tts.getDefaultVoice;
      if (defaultVoice is Map) {
        final Map<String, String> mapped = {};
        defaultVoice.forEach(
          (k, v) => mapped[k.toString()] = v.toString(),
        );
        if (mapped.isNotEmpty) {
          await tts.setVoice(mapped);
        }
      }
    } catch (_) {}
  }

  static final RegExp _tokenSplitter = RegExp(r'[^a-z0-9]+');
  static final RegExp _femaleTokenPattern = RegExp(r'^female\d*$');
  static final RegExp _maleTokenPattern = RegExp(r'^male\d*$');

  static const Set<String> _femaleVoiceNames = {
    'sfg',
    'tpf',
    'samantha',
    'karen',
    'ava',
    'allison',
    'kate',
    'serena',
    'martha',
    'isha',
    'sangeeta',
    'veena',
    'laila',
    'mariam',
    'lekha',
    'monica',
    'paulina',
    'woman',
    'girl',
  };

  static const Set<String> _maleVoiceNames = {
    'iol',
    'iom',
    'rjs',
    'fis',
    'daniel',
    'oliver',
    'arthur',
    'aaron',
    'lee',
    'russell',
    'gordon',
    'rishi',
    'maged',
    'tarik',
    'jorge',
    'diego',
    'man',
    'boy',
  };

  /// Maps available device voices to the best deterministic voice for [preset]
  /// and [targetLocale].
  ///
  /// Strictly separates English (`en-*`) accent/gender presets from non-English
  /// locales so English heuristics never misroute translated or localized speech.
  @visibleForTesting
  static Map<String, String>? resolveVoice(
    List<dynamic> voices,
    TtsVoicePreset preset,
    String targetLocale,
  ) {
    if (preset == TtsVoicePreset.systemDefault) {
      return null;
    }

    final List<_VoiceCandidate> voiceList = [];
    for (final v in voices) {
      if (v is Map) {
        final name = (v['name'] ?? '').toString().trim();
        final locale = (v['locale'] ?? '').toString().trim();
        if (name.isNotEmpty) {
          voiceList.add(_VoiceCandidate(name: name, locale: locale));
        }
      }
    }

    if (voiceList.isEmpty) return null;

    final targetLower = targetLocale.toLowerCase().replaceAll('_', '-');
    final targetParts = targetLower.split('-');
    final baseLang = targetParts.first;
    final targetRegion = _extractBcpRegion(targetParts);

    // Filter strictly to voices belonging to the target base language.
    final matchingLocaleVoices = voiceList.where((v) {
      return v.localeLower == baseLang ||
          v.localeLower.startsWith('$baseLang-');
    }).toList();

    // Never force a mismatched language voice onto an unsupported locale.
    if (matchingLocaleVoices.isEmpty) {
      return null;
    }

    if (baseLang == 'en') {
      return _resolveEnglishVoice(
        matchingLocaleVoices,
        preset,
        targetRegion: targetRegion,
      );
    }

    return _resolveNonEnglishVoice(
      matchingLocaleVoices,
      preset,
      targetLower,
      baseLang,
    );
  }

  static String _extractBcpRegion(List<String> lowerParts) {
    for (int i = 1; i < lowerParts.length; i++) {
      final part = lowerParts[i];
      if (part.length == 2 && _regionPattern.hasMatch(part)) {
        return part;
      }
    }
    return '';
  }

  static final RegExp _regionPattern = RegExp(r'^[a-z]{2}$');

  static const Set<String> _ukCuratedTokens = {
    'rjs',
    'fis',
    'oliver',
    'kate',
    'arthur',
  };
  static const Set<String> _auCuratedTokens = {'karen', 'lee', 'russell'};
  static const Set<String> _inCuratedTokens = {'rishi', 'isha', 'sangeeta'};

  static Map<String, String>? _resolveEnglishVoice(
    List<_VoiceCandidate> englishVoices,
    TtsVoicePreset preset, {
    required String targetRegion,
  }) {
    // Isolate each accent strictly to its target region so US local voices
    // never hijack Indian, Australian, or British pronunciation — and honor an
    // explicit regional locale override (e.g. 'en-IN') even under US presets.
    final presetRegion = switch (preset) {
      TtsVoicePreset.britishAccent => 'gb',
      TtsVoicePreset.australianAccent => 'au',
      TtsVoicePreset.indianEnglish => 'in',
      _ => 'us',
    };
    final effectiveRegion =
        targetRegion.isNotEmpty ? targetRegion : presetRegion;

    _VoiceCandidate? selected;
    if (effectiveRegion == 'gb') {
      selected = _pickRegionalAccentVoice(
        englishVoices,
        region: 'gb',
        priorityTokens: _ukCuratedTokens,
        fallbackTokens: _ukCuratedTokens,
      );
    } else if (effectiveRegion == 'au') {
      selected = _pickRegionalAccentVoice(
        englishVoices,
        region: 'au',
        fallbackTokens: _auCuratedTokens,
      );
    } else if (effectiveRegion == 'in') {
      selected = _pickRegionalAccentVoice(
        englishVoices,
        region: 'in',
        fallbackTokens: _inCuratedTokens,
      );
    } else if (preset == TtsVoicePreset.friendlyTeacher) {
      final pool = _preferEnglishRegion(englishVoices, effectiveRegion);
      selected =
          _firstMatchingPreferLocal(
            pool,
            (v) => v.tokens.contains('sfg') || v.tokens.contains('tpf'),
          ) ??
          _firstMatchingPreferLocal(pool, _isExplicitFemaleVoice) ??
          _firstMatchingPreferLocal(pool, (v) => !_isExplicitMaleVoice(v)) ??
          pool.first;
    } else if (preset == TtsVoicePreset.clearGuide) {
      final pool = _preferEnglishRegion(englishVoices, effectiveRegion);
      selected =
          _firstMatchingPreferLocal(
            pool,
            (v) => v.tokens.contains('iol') || v.tokens.contains('iom'),
          ) ??
          _firstMatchingPreferLocal(pool, _isExplicitMaleVoice) ??
          _firstMatchingPreferLocal(pool, (v) => !_isExplicitFemaleVoice(v)) ??
          pool.first;
    } else {
      final pool = _preferEnglishRegion(englishVoices, effectiveRegion);
      selected = pool.isNotEmpty ? pool.first : null;
    }

    if (selected == null) return null;
    return {'name': selected.name, 'locale': selected.locale};
  }

  static _VoiceCandidate? _pickRegionalAccentVoice(
    List<_VoiceCandidate> englishVoices, {
    required String region,
    required Set<String> fallbackTokens,
    Set<String>? priorityTokens,
  }) {
    final regionPool = englishVoices
        .where(
          (v) =>
              v.region == region || v.tokens.any(fallbackTokens.contains),
        )
        .toList();
    if (regionPool.isEmpty) return null;

    if (priorityTokens != null && priorityTokens.isNotEmpty) {
      for (final v in regionPool) {
        if (v.region == region && v.tokens.any(priorityTokens.contains)) {
          return v;
        }
      }
    }
    return regionPool.first;
  }

  static List<_VoiceCandidate> _preferEnglishRegion(
    List<_VoiceCandidate> voices,
    String region,
  ) {
    final regional = voices.where((v) => v.region == region).toList();
    return regional.isNotEmpty ? regional : voices;
  }

  static _VoiceCandidate? _firstMatchingPreferLocal(
    List<_VoiceCandidate> pool,
    bool Function(_VoiceCandidate) predicate,
  ) {
    final matches = pool.where(predicate).toList();
    if (matches.isEmpty) return null;
    for (final v in matches) {
      if (!v.tokens.contains('network')) return v;
    }
    return matches.first;
  }

  static Map<String, String>? _resolveNonEnglishVoice(
    List<_VoiceCandidate> matchingLocaleVoices,
    TtsVoicePreset preset,
    String targetLower,
    String baseLang,
  ) {
    int scoreCandidate(_VoiceCandidate v) {
      return _nonEnglishQualityScore(v, targetLower, baseLang) +
          _nonEnglishStyleScore(v, preset);
    }

    _VoiceCandidate best = matchingLocaleVoices.first;
    int bestScore = scoreCandidate(best);

    for (int i = 1; i < matchingLocaleVoices.length; i++) {
      final candidate = matchingLocaleVoices[i];
      final candidateScore = scoreCandidate(candidate);
      if (candidateScore > bestScore ||
          (candidateScore == bestScore &&
              _compareDeterministic(candidate, best) < 0)) {
        best = candidate;
        bestScore = candidateScore;
      }
    }

    return {'name': best.name, 'locale': best.locale};
  }

  static int _nonEnglishQualityScore(
    _VoiceCandidate v,
    String targetLower,
    String baseLang,
  ) {
    int score = 0;

    // 1. Dialect precision
    if (v.localeLower == targetLower) {
      score += 40;
    } else if (baseLang == 'ar' && v.localeLower == 'ar-xa') {
      // Google Android Speech Services serves modern standard Arabic as 'ar-xa'.
      score += 32;
    } else if (v.localeLower == baseLang) {
      score += 20;
    }

    // 2. Local offline voices stay fast and consistent; penalize unstable network voices.
    if (v.tokens.contains('network')) {
      score -= 100;
    } else if (v.tokens.contains('local')) {
      score += 25;
    }

    if (v.tokens.contains('enhanced') ||
        v.tokens.contains('premium') ||
        v.tokens.contains('neural')) {
      score += 20;
    }

    if (v.tokens.contains('compact') || v.tokens.contains('espeak')) {
      score -= 20;
    }

    return score;
  }

  static int _nonEnglishStyleScore(_VoiceCandidate v, TtsVoicePreset preset) {
    final bool isFemale = _isExplicitFemaleVoice(v);
    final bool isMale = _isExplicitMaleVoice(v);

    // Apply only a gentle gender hint when the OS exposes explicit gender metadata/names;
    // regional English accent presets remain neutral so non-English always locks to the top local voice.
    return switch (preset) {
      TtsVoicePreset.friendlyTeacher => isFemale ? 10 : (isMale ? -5 : 0),
      TtsVoicePreset.clearGuide => isMale ? 10 : (isFemale ? -5 : 0),
      _ => 0,
    };
  }

  static bool _isExplicitFemaleVoice(_VoiceCandidate v) {
    return v.tokens.any(
      (t) => _femaleTokenPattern.hasMatch(t) || _femaleVoiceNames.contains(t),
    );
  }

  static bool _isExplicitMaleVoice(_VoiceCandidate v) {
    return v.tokens.any(
      (t) => _maleTokenPattern.hasMatch(t) || _maleVoiceNames.contains(t),
    );
  }

  static int _compareDeterministic(_VoiceCandidate a, _VoiceCandidate b) {
    final locCmp = a.localeLower.compareTo(b.localeLower);
    if (locCmp != 0) return locCmp;
    return a.nameLower.compareTo(b.nameLower);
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

/// Normalized representation of an OS-reported TTS voice for deterministic ranking.
class _VoiceCandidate {
  final String name;
  final String locale;
  final String nameLower;
  final String localeLower;
  final String region;
  final Set<String> tokens;

  _VoiceCandidate({
    required this.name,
    required this.locale,
  }) : nameLower = name.toLowerCase(),
       localeLower = locale.toLowerCase().replaceAll('_', '-'),
       region = _extractRegion(locale),
       tokens = name
           .toLowerCase()
           .split(TtsVoiceHelper._tokenSplitter)
           .where((t) => t.isNotEmpty)
           .toSet();

  static String _extractRegion(String locale) {
    final parts = locale.toLowerCase().replaceAll('_', '-').split('-');
    return TtsVoiceHelper._extractBcpRegion(parts);
  }
}
