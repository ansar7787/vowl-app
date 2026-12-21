import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';

/// Clean-White Swiss Bento progressive ad-unlock modal for `/daily-words`
/// words 6–7, 8–9, and 10 (single-line CTAs, zero ellipsis).
class DailyWordsGateSheet extends StatefulWidget {
  final int gateStep;
  final VoidCallback onUnlocked;
  final VoidCallback onDismissed;

  const DailyWordsGateSheet({
    super.key,
    required this.gateStep,
    required this.onUnlocked,
    required this.onDismissed,
  });

  static Future<bool> show(BuildContext context, {required int gateStep}) async {
    final completer = Completer<bool>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => DailyWordsGateSheet(
        gateStep: gateStep,
        onUnlocked: () {
          if (!completer.isCompleted) completer.complete(true);
        },
        onDismissed: () {
          if (!completer.isCompleted) completer.complete(false);
        },
      ),
    );
    return completer.future;
  }

  @override
  State<DailyWordsGateSheet> createState() => _DailyWordsGateSheetState();
}

class _DailyWordsGateSheetState extends State<DailyWordsGateSheet> {
  bool _isLoadingAd = false;

  void _watchAd() {
    if (_isLoadingAd || !di.sl.isRegistered<AdService>()) return;
    setState(() => _isLoadingAd = true);
    var earned = false;
    di.sl<AdService>().showRewardedAd(
      context: context,
      isPremium: false,
      onUserEarnedReward: (_) {
        earned = true;
        if (di.sl.isRegistered<DailyWordsService>()) {
          unawaited(di.sl<DailyWordsService>().unlockNextAdTierToday());
        }
        widget.onUnlocked();
      },
      onDismissed: () {
        if (!mounted) return;
        setState(() => _isLoadingAd = false);
        if (earned) Navigator.of(context).pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amber = context.isDark ? AppColors.amber400 : AppColors.amber600;

    final (title, desc, badge) = switch (widget.gateStep) {
      1 => (
          context.tr('daily_words.gate1_title', fallback: 'Unlock Words 6 & 7'),
          context.tr(
            'daily_words.gate1_desc',
            fallback: 'Watch 1 short ad to unlock the next 2 words today.',
          ),
          context.tr('daily_words.gate1_badge', fallback: 'Words 6–7'),
        ),
      2 => (
          context.tr('daily_words.gate2_title', fallback: 'Unlock Words 8 & 9'),
          context.tr(
            'daily_words.gate2_desc',
            fallback: 'Watch 1 short ad to unlock the next 2 words today.',
          ),
          context.tr('daily_words.gate2_badge', fallback: 'Words 8–9'),
        ),
      _ => (
          context.tr('daily_words.gate3_title', fallback: 'Unlock Final Word'),
          context.tr(
            'daily_words.gate3_desc',
            fallback: 'Watch 1 short ad to unlock Word 10 today.',
          ),
          context.tr('daily_words.gate3_badge', fallback: 'Word 10'),
        ),
    };

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
              Align(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: indigo.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge,
                    style: textTheme.labelSmall?.copyWith(
                      color: indigo,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.headlineSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                desc,
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              VowlBentoButton(
                label: _isLoadingAd
                    ? context.tr('store.loading_ad', fallback: 'Loading Ad...')
                    : context.tr('daily_words.watch_ad', fallback: 'Watch Ad'),
                leadingIcon: Icons.play_circle_fill_rounded,
                borderRadius: 14,
                minHeight: 50,
                onTap: _isLoadingAd ? null : _watchAd,
              ),
              const SizedBox(height: 10),
              VowlBentoButton(
                label: context.tr('daily_words.go_premium', fallback: 'Go Premium'),
                leadingIcon: Icons.workspace_premium_rounded,
                backgroundColor: tokens.surfaceVariant,
                foregroundColor: amber,
                borderColor: tokens.border,
                borderRadius: 14,
                minHeight: 50,
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onDismissed();
                  context.push(AppRouter.premiumRoute);
                },
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onDismissed();
                },
                child: Text(
                  context.tr('common.maybe_later', fallback: 'Maybe later'),
                  style: textTheme.labelLarge?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
