import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/daily_completion_bus.dart';
import 'package:vowl/core/utils/discovery_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Pure persistence and progress controller for [QuestSequencePage].
///
/// Tracks the day-scoped quest sequence list, step progress, and completion
/// markers across `SharedPreferences` and `UserEntity.completedLevels`.
class QuestSequenceController {
  final String sequenceId;
  List<GameQuest> quests;
  int currentIndex = 0;
  bool isLaunching = false;
  bool hasFinishedSequence = false;

  QuestSequenceController({
    required this.sequenceId,
    required List<GameQuest> initialQuests,
  }) : quests = List<GameQuest>.from(initialQuests);

  String get canonicalId => DiscoveryHelper.canonicalSequenceId(sequenceId);

  bool get isFinished => quests.isNotEmpty && currentIndex >= quests.length;

  double get progress =>
      quests.isEmpty ? 0.0 : (currentIndex / quests.length).clamp(0.0, 1.0);

  String resolveTitle(BuildContext context) {
    switch (sequenceId) {
      case 'smart_recommendation':
      case 'smart_focus':
        return context.tr('home.discovery_smartfocus_title', fallback: 'Smart Focus');
      case 'daily_duo':
      case 'daily_workout':
        return context.tr('home.discovery_dailyworkout_title', fallback: 'Daily Workout');
      case 'speed_blitz':
      case 'rapid_recall':
        return context.tr('home.discovery_rapidrecall_title', fallback: 'Rapid Recall');
      case 'grammar_pro':
      case 'sentence_lab':
        return context.tr('home.discovery_sentencelab_title', fallback: 'Sentence Lab');
      default:
        return context.tr('home.discovery_default_title', fallback: 'Themed Quest');
    }
  }

  String resolveBadge() {
    switch (sequenceId) {
      case 'smart_recommendation':
      case 'smart_focus':
        return 'ADAPTIVE';
      case 'daily_duo':
      case 'daily_workout':
        return 'DAILY MIX';
      case 'speed_blitz':
      case 'rapid_recall':
        return 'BLITZ';
      case 'grammar_pro':
      case 'sentence_lab':
        return 'SYNTAX';
      default:
        return 'TRACK';
    }
  }

  Color resolveAccentColor({required bool isDark}) {
    switch (sequenceId) {
      case 'smart_recommendation':
      case 'smart_focus':
        return AppColors.indigo500;
      case 'daily_duo':
      case 'daily_workout':
        return CategoryColors.accent;
      case 'speed_blitz':
      case 'rapid_recall':
        return AppColors.amber600;
      case 'grammar_pro':
      case 'sentence_lab':
        return isDark ? AppColors.emerald400 : AppColors.emerald600;
      default:
        return AppColors.indigo500;
    }
  }

  String resolveReplayRoute(GameQuest quest) {
    final subtype = quest.subtype?.name ?? '';
    final category = quest.subtype != null
        ? quest.subtype!.category.serializedName
        : (quest.type?.serializedName ?? 'speaking');
    return '/game?category=$category&subtype=$subtype&level=${quest.difficulty}';
  }

  ({String category, String gameType, int level}) resolveStepTarget(
    GameQuest quest,
  ) {
    final category = quest.subtype != null
        ? quest.subtype!.category.serializedName
        : (quest.type?.serializedName ?? 'speaking');
    final gameType = quest.subtype != null
        ? quest.subtype!.name
        : DiscoveryHelper.primarySubtypeForCategory(
            quest.type ?? QuestType.speaking,
          ).name;
    return (category: category, gameType: gameType, level: quest.difficulty);
  }

  String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> restoreProgress(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = _todayString();
      final cid = canonicalId;
      final legacyId = DiscoveryHelper.legacySequenceId(cid);

      final completedToday =
          prefs.getString('vowl_sequence_completed_${cid}_$userId') ??
          prefs.getString('vowl_sequence_completed_${legacyId}_$userId') ??
          prefs.getString('vowl_sequence_completed_${cid}_guest') ??
          prefs.getString('vowl_sequence_completed_${sequenceId}_$userId');
      if (completedToday == todayStr) {
        hasFinishedSequence = true;
        currentIndex = quests.length;
        return;
      }

      final questsVal =
          prefs.getString('vowl_sequence_quests_${cid}_$userId') ??
          prefs.getString('vowl_sequence_quests_${sequenceId}_$userId');
      if (questsVal != null && questsVal.startsWith('$todayStr|')) {
        final payload = questsVal.substring(todayStr.length + 1);
        final restored = <GameQuest>[];
        for (final entry in payload.split(';')) {
          if (entry.isEmpty) continue;
          final parts = entry.split(':');
          if (parts.length >= 3) {
            final level = int.tryParse(parts[1]) ?? 1;
            final subtype = GameSubtype.fromString(parts[0]);
            restored.add(
              GameQuest(
                id: '${subtype.name}_$level',
                type: subtype.category,
                subtype: subtype,
                instruction: parts[2],
                difficulty: level,
              ),
            );
          }
        }
        if (restored.isNotEmpty) {
          quests = restored;
          DiscoveryHelper.setCachedTrack(
            cid,
            userId,
            restored,
            date: todayStr,
          );
        }
      } else if (quests.isNotEmpty) {
        final payload = quests
            .map(
              (q) =>
                  '${q.subtype?.name ?? ''}:${q.difficulty}:${q.instruction}',
            )
            .join(';');
        await prefs.setString(
          'vowl_sequence_quests_${cid}_$userId',
          '$todayStr|$payload',
        );
        DiscoveryHelper.setCachedTrack(cid, userId, quests, date: todayStr);
      }

      final stepVal =
          prefs.getString('vowl_sequence_step_${cid}_$userId') ??
          prefs.getString('vowl_sequence_step_${sequenceId}_$userId');
      if (stepVal != null && stepVal.startsWith('${todayStr}_')) {
        final parts = stepVal.split('_');
        if (parts.length >= 2) {
          final savedStep = int.tryParse(parts[1]);
          if (savedStep != null) {
            currentIndex = savedStep.clamp(0, quests.length);
          }
        }
      }
    } catch (_) {}
  }

  Future<void> syncWithUser(UserEntity? user, String userId) async {
    isLaunching = false;
    if (user == null) return;
    if (isFinished) {
      await recordCompletionLocally(userId);
      return;
    }

    int computed = 0;
    for (int i = 0; i < quests.length; i++) {
      final q = quests[i];
      final subtype = q.subtype?.name ?? '';
      final cleared =
          user.completedLevels[subtype]?.contains(q.difficulty) ?? false;
      if (cleared) {
        computed = i + 1;
      } else {
        break;
      }
    }

    if (computed > currentIndex) {
      currentIndex = computed.clamp(0, quests.length);
      await saveStepProgress(userId);
    } else if (currentIndex >= quests.length) {
      await recordCompletionLocally(userId);
    }
  }

  Future<void> saveStepProgress(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = _todayString();
      final cid = canonicalId;
      final legacyId = DiscoveryHelper.legacySequenceId(cid);
      await prefs.setString(
        'vowl_sequence_step_${cid}_$userId',
        '${todayStr}_$currentIndex',
      );
      if (legacyId != cid) {
        await prefs.setString(
          'vowl_sequence_step_${legacyId}_$userId',
          '${todayStr}_$currentIndex',
        );
      }
      if (sequenceId != cid && sequenceId != legacyId) {
        await prefs.setString(
          'vowl_sequence_step_${sequenceId}_$userId',
          '${todayStr}_$currentIndex',
        );
      }
      if (currentIndex >= quests.length) {
        await recordCompletionLocally(userId);
      }
    } catch (_) {}
  }

  Future<void> recordCompletionLocally(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = _todayString();
      final cid = canonicalId;
      final legacyId = DiscoveryHelper.legacySequenceId(cid);

      await prefs.setString(
        'vowl_sequence_completed_${cid}_$userId',
        todayStr,
      );
      await prefs.setString(
        'vowl_sequence_step_${cid}_$userId',
        '${todayStr}_${quests.length}',
      );
      if (legacyId != cid) {
        await prefs.setString(
          'vowl_sequence_completed_${legacyId}_$userId',
          todayStr,
        );
        await prefs.setString(
          'vowl_sequence_step_${legacyId}_$userId',
          '${todayStr}_${quests.length}',
        );
      }
      if (userId != 'guest') {
        await prefs.setString(
          'vowl_sequence_completed_${cid}_guest',
          todayStr,
        );
        if (legacyId != cid) {
          await prefs.setString(
            'vowl_sequence_completed_${legacyId}_guest',
            todayStr,
          );
        }
      }
      DailyCompletionBus.notifyCompleted();
    } catch (_) {}
  }
}
