import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/game_mechanics/typing/type_to_confirm_overlay.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/daily_words/domain/entities/word_progress.dart';
import 'package:vowl/features/daily_words/presentation/bloc/daily_words_bloc.dart';
import 'package:vowl/features/home/presentation/utils/home_ritual_service.dart';

/// Clean-White Swiss Bento modal practice prompt to promote a [WordProgress]
/// entry cleanly into higher spaced-repetition mastery.
class WordBankReviewDialog {
  WordBankReviewDialog._();

  static Future<void> show(
    BuildContext context, {
    required WordProgress progress,
    required String definition,
  }) {
    final dailyBloc = context.read<DailyWordsBloc>();
    final uid = context.read<AuthBloc>().state.user?.id;

    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        final tokens = modalCtx.tokens;
        final textTheme = Theme.of(modalCtx).textTheme;
        final indigo = modalCtx.isDark
            ? AppColors.indigo400
            : AppColors.indigo600;
        final emerald = modalCtx.isDark
            ? AppColors.emerald400
            : AppColors.emerald600;

        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(modalCtx).bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              border: Border(top: BorderSide(color: tokens.border)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: tokens.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(
                          Icons.workspace_premium_rounded,
                          color: emerald,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            modalCtx.tr(
                              'word_bank.test_mastery_header',
                              args: [progress.word],
                              fallback: 'Test for Mastery · ${progress.word}',
                            ),
                            softWrap: true,
                            style: textTheme.titleLarge?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (definition.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: tokens.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: tokens.border),
                        ),
                        child: Text(
                          definition,
                          softWrap: true,
                          style: textTheme.bodyMedium?.copyWith(
                            color: tokens.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TypeToConfirmOverlay(
                      expectedText: progress.word,
                      displayText: progress.word,
                      primaryColor: indigo,
                      isPositioned: false,
                      allowSkip: false,
                      onConfirmed: () {
                        Navigator.of(modalCtx).pop();
                        if (di.sl.isRegistered<HapticService>()) {
                          di.sl<HapticService>().success();
                        }
                        if (di.sl.isRegistered<SoundService>()) {
                          di.sl<SoundService>().playCorrect();
                        }
                        if (uid != null && uid.isNotEmpty) {
                          unawaited(
                            HomeRitualService.markWordReviewCompletedToday(uid),
                          );
                        }
                        dailyBloc.add(
                          DailyWordReviewed(
                            wordId: progress.wordId,
                            correct: true,
                            promoteToMastered: true,
                          ),
                        );
                      },
                      onSkipped: () => Navigator.of(modalCtx).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
