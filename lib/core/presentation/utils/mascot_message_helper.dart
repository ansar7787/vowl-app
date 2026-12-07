import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/vowl_mascot.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Centralized utility for determining the mascot's message and emotional state
/// across all game modes, eliminating switch-statement duplication in features.
///
/// Performance: All message key lookups are O(1) via [Map] constants
/// (previously O(n) switch chains).
class MascotMessageHelper {
  MascotMessageHelper._();

  // ─── Message key tables ──────────────────────────────────────────────────
  // Each state maps category string → i18n key.
  // Missing categories fall back to the `default` entry.

  static const _completeKeys = <String, String>{
    'grammar': 'mascot.complete_grammar',
    'vocabulary': 'mascot.complete_vocabulary',
    'elite_mastery': 'mascot.complete_elite_mastery',
    'speaking': 'mascot.complete_speaking',
    'writing': 'mascot.complete_writing',
    'reading': 'mascot.complete_reading',
    'listening': 'mascot.complete_listening',
    'roleplay': 'mascot.complete_roleplay',
    'accent': 'mascot.complete_accent',
    '': 'mascot.complete_default',
  };

  static const _correctKeys = <String, String>{
    'grammar': 'mascot.correct_grammar',
    'vocabulary': 'mascot.correct_vocabulary',
    'elite_mastery': 'mascot.correct_elite_mastery',
    'speaking': 'mascot.correct_speaking',
    'writing': 'mascot.correct_writing',
    'reading': 'mascot.correct_reading',
    'listening': 'mascot.correct_listening',
    'roleplay': 'mascot.correct_roleplay',
    'accent': 'mascot.correct_accent',
    '': 'mascot.correct_default',
  };

  static const _incorrectKeys = <String, String>{
    'grammar': 'mascot.incorrect_grammar',
    'vocabulary': 'mascot.incorrect_vocabulary',
    'elite_mastery': 'mascot.incorrect_elite_mastery',
    'speaking': 'mascot.incorrect_speaking',
    'writing': 'mascot.incorrect_writing',
    'reading': 'mascot.incorrect_reading',
    'listening': 'mascot.incorrect_listening',
    'roleplay': 'mascot.incorrect_roleplay',
    'accent': 'mascot.incorrect_accent',
    '': 'mascot.incorrect_default',
  };

  // Hint messages only exist for a subset of categories.
  static const _hintKeys = <String, String>{
    'speaking': 'mascot.hint_speaking',
    'reading': 'mascot.hint_reading',
    'writing': 'mascot.hint_writing',
    '': 'mascot.hint_default',
  };

  static const _idleKeys = <String, String>{
    'grammar': 'mascot.idle_grammar',
    'vocabulary': 'mascot.idle_vocabulary',
    'elite_mastery': 'mascot.idle_elite_mastery',
    'speaking': 'mascot.idle_speaking',
    'writing': 'mascot.idle_writing',
    'reading': 'mascot.idle_reading',
    'listening': 'mascot.idle_listening',
    'roleplay': 'mascot.idle_roleplay',
    'accent': 'mascot.idle_accent',
    '': 'mascot.idle_default',
  };

  // ─── Public API ──────────────────────────────────────────────────────────

  /// Determines the mascot's emotional display state from current game context.
  ///
  /// Production UX rules:
  /// - `happy` on completion or correct answer
  /// - `sad` during wrong-answer feedback or game over
  /// - `worried` when a hint is used or player is on their last life (`<= 1`)
  /// - `thinking` during AI/loading
  /// - `closed` when idle > 60s
  /// - `neutral` otherwise (losing 1 of 3 lives stays encouraging, not permanently sad/worried)
  static VowlMascotState getMascotState({
    required bool isComplete,
    required bool isGameOver,
    required bool isAnswered,
    required bool? isCorrect,
    required int lives,
    int maxLives = 3,
    bool isHintUsed = false,
    bool isThinking = false,
    bool isIdle = false,
  }) {
    if (isThinking) return VowlMascotState.thinking;
    if (isIdle) return VowlMascotState.closed;
    if (isComplete) return VowlMascotState.happy;
    if (isGameOver) return VowlMascotState.sad;
    if (isAnswered) {
      return isCorrect == true
          ? VowlMascotState.happy
          : VowlMascotState.sad;
    }
    // isCorrect can be non-null before isAnswered is set (e.g., mid-transition).
    if (isCorrect == true) return VowlMascotState.happy;
    if (isCorrect == false) return VowlMascotState.sad;
    if (isHintUsed || (lives <= 1 && maxLives > 1)) {
      return VowlMascotState.worried;
    }
    return VowlMascotState.neutral;
  }

  /// Returns a localised message string for the mascot speech bubble.
  ///
  /// [category] — game category name (e.g. `'grammar'`, `'vocabulary'`).
  /// [mascotId] — user-selected mascot identifier.
  static String getMessage(
    BuildContext context, {
    required String category,
    required String mascotId,
    required bool isComplete,
    required bool isAnswered,
    required bool? isCorrect,
    required int lives,
    int maxLives = 3,
    String? customNickname,
  }) {
    final lowerCat = category.toLowerCase();
    String? resolvedNickname = customNickname;
    if (resolvedNickname == null) {
      try {
        resolvedNickname =
            context.read<AuthBloc>().state.user?.getBuddyNickname(mascotId);
      } catch (_) {}
    }
    final mascotName = VowlAssets.resolveBuddyDisplayName(
      mascotId,
      customNickname: resolvedNickname,
      context: context,
    );
    final mascotEmoji = VowlAssets.getMascotEmoji(mascotId);

    // Normalise the category key: handle 'elitemastery' → 'elite_mastery'.
    final catKey = _normaliseCategoryKey(lowerCat);

    String raw;
    if (isComplete) {
      raw = context.tr(
        _completeKeys[catKey] ?? _completeKeys['']!,
        args: [''],
      );
    } else if (isCorrect == true) {
      raw = context.tr(
        _correctKeys[catKey] ?? _correctKeys['']!,
        args: [''],
      );
    } else if (isCorrect == false) {
      raw = context.tr(
        _incorrectKeys[catKey] ?? _incorrectKeys['']!,
        args: [''],
      );
    } else if (lives < maxLives && !isAnswered) {
      // Use category-specific hint key only where one is defined.
      final hintKey = _hintKeys.containsKey(catKey) ? catKey : '';
      raw = context.tr(_hintKeys[hintKey]!, args: ['']);
    } else {
      raw = context.tr(
        _idleKeys[catKey] ?? _idleKeys['']!,
        args: [mascotName, ''],
      );
    }

    // Strip duplicate mascot emojis, leftover empty placeholders, and trim extra whitespace.
    // The buddy avatar is already visually rendered; repeating the emoji inside speech bubble is redundant.
    return raw
        .replaceAll(mascotEmoji, '')
        .replaceAll('{}', '')
        .replaceAll('  ', ' ')
        .trim();
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────

  /// Normalises various spellings of category names to canonical lookup keys.
  static String _normaliseCategoryKey(String lowerCat) {
    if (lowerCat == 'elitemastery' || lowerCat == 'elite_mastery') {
      return 'elite_mastery';
    }
    const valid = {
      'grammar',
      'vocabulary',
      'speaking',
      'writing',
      'reading',
      'listening',
      'roleplay',
      'accent',
    };
    return valid.contains(lowerCat) ? lowerCat : '';
  }
}
