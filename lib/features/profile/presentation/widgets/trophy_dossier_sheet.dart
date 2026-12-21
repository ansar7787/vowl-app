import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/domain/usecases/claim_badge_reward.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/profile/domain/models/trophy_metadata.dart';
import 'package:vowl/features/profile/presentation/bloc/trophy_room_cubit.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_dossier_preview_card.dart';
import 'package:vowl/features/social_share/services/social_share_rasterizer.dart';

/// Clean Swiss Bento achievement dossier modal with bounty claim, share & practice CTA (`<= 235` lines).
class TrophyDossierSheet extends StatefulWidget {
  final TrophyMetadata metadata;
  final bool isEarned;
  final UserEntity? user;

  const TrophyDossierSheet({
    super.key,
    required this.metadata,
    required this.isEarned,
    this.user,
  });

  static Future<void> show({
    required BuildContext context,
    required TrophyMetadata metadata,
    required bool isEarned,
    UserEntity? user,
  }) {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
    } catch (_) {}
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TrophyDossierSheet(metadata: metadata, isEarned: isEarned, user: user),
    );
  }

  @override
  State<TrophyDossierSheet> createState() => _TrophyDossierSheetState();
}

class _TrophyDossierSheetState extends State<TrophyDossierSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  late final ConfettiController _confetti = ConfettiController(duration: const Duration(seconds: 2));
  bool _claiming = false;
  bool _sharing = false;
  bool _claimedLocally = false;
  String? _errorMsg;

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _claimBounty() async {
    if (_claiming) return;
    setState(() { _claiming = true; _errorMsg = null; });
    try {
      if (!di.sl.isRegistered<ClaimBadgeReward>()) {
        setState(() => _errorMsg = context.tr('profile.claim_unavailable', fallback: 'Claim service unavailable.'));
        return;
      }
      final result = await di.sl<ClaimBadgeReward>()(widget.metadata.id);
      if (!mounted) return;
      result.fold(
        (failure) {
          final msg = failure.message == 'trophy-already-claimed'
              ? 'This trophy bounty has already been claimed.'
              : (failure.message == 'trophy-not-earned'
                    ? 'Unlock this trophy first before claiming.'
                    : 'Claim failed: ${failure.message}');
          setState(() => _errorMsg = msg);
          CustomSnackBar.show(context: context, message: msg, type: CustomSnackBarType.error);
        },
        (_) {
          if (di.sl.isRegistered<SoundService>()) di.sl<SoundService>().playCoinTally(count: 8);
          if (!VowlMotion.shouldReduceMotion(context)) _confetti.play();
          setState(() => _claimedLocally = true);
          CustomSnackBar.show(
            context: context,
            message: 'Bounty Claimed! +${widget.metadata.xpReward} XP, +${widget.metadata.coinReward} Coins',
            type: CustomSnackBarType.success,
          );
          if (di.sl.isRegistered<AuthBloc>()) di.sl<AuthBloc>().add(const AuthReloadUser());
        },
      );
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }

  Future<void> _shareTrophy() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      await SocialShareRasterizer.captureAndShare(
        boundaryKey: _boundaryKey,
        shareText: 'Unlocked ${widget.metadata.name} on Vowl!',
        subject: 'Vowl Trophy: ${widget.metadata.name}',
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _practiceNow() {
    final router = GoRouter.of(context);
    Navigator.pop(context);
    const valid = {'speaking', 'listening', 'reading', 'writing', 'grammar', 'vocabulary', 'accent', 'roleplay', 'elitemastery'};
    final cat = widget.metadata.category.toLowerCase().trim();
    if (valid.contains(cat)) {
      router.push('${AppRouter.categoryGamesRoute}?category=$cat');
    } else {
      router.go(AppRouter.gamesRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigoAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = context.isDark ? AppColors.emerald400 : AppColors.emerald600;
    final amberAccent = context.isDark ? AppColors.amber400 : AppColors.amber600;
    final roseAccent = context.isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C);

    final canonical = TrophyRoomCubit.canonicalizeBadgeId(widget.metadata.id);
    final claimedList = widget.user?.claimedBadgeRewards ?? const <String>[];
    final isClaimed = _claimedLocally || claimedList.contains(widget.metadata.id) || claimedList.contains(canonical);
    final ratio = widget.isEarned ? 1.0 : widget.metadata.calculateProgress(widget.user, widget.user?.badges ?? const []);
    final label = widget.metadata.getProgressLabel(widget.user, widget.user?.badges ?? const []);

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16, 10, 16, 20 + MediaQuery.paddingOf(context).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 36),
                    Container(width: 36, height: 4, decoration: BoxDecoration(color: tokens.divider, borderRadius: BorderRadius.circular(2))),
                    IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, size: 20, color: tokens.textSecondary)),
                  ],
                ),
                const SizedBox(height: 6),
                TrophyDossierPreviewCard(
                  boundaryKey: _boundaryKey,
                  metadata: widget.metadata,
                  isEarnedEffective: widget.isEarned,
                  progressRatio: ratio,
                  progressLabel: label,
                ),
                const SizedBox(height: 12),
                if (_errorMsg != null) ...[
                  VowlBentoCard(
                    borderRadius: 10,
                    borderColor: roseAccent,
                    padding: const EdgeInsets.all(10),
                    child: Text(_errorMsg!, softWrap: true, style: textTheme.labelSmall?.copyWith(color: roseAccent, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 8),
                ],
                if (widget.isEarned) ...[
                  if (!isClaimed)
                    VowlBentoButton(
                      label: _claiming ? '...' : context.tr('profile.claim_bounty_cta', fallback: 'Claim Bounty'),
                      leadingIcon: Icons.card_giftcard_rounded,
                      backgroundColor: amberAccent,
                      onTap: _claiming ? null : _claimBounty,
                    )
                  else
                    VowlBentoCard(
                      borderRadius: 12,
                      borderColor: emeraldAccent,
                      backgroundColor: tokens.bentoCompartment,
                      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(LucideIcons.checkCircle, size: 16, color: emeraldAccent),
                          const SizedBox(width: 6),
                          Text(context.tr('profile.bounty_claimed_label', fallback: 'Bounty Claimed'), style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w900, color: emeraldAccent)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  VowlBentoButton(
                    label: _sharing ? '...' : context.tr('common.share', fallback: 'Share Trophy'),
                    leadingIcon: LucideIcons.share2,
                    backgroundColor: tokens.bentoCompartment,
                    foregroundColor: tokens.textPrimary,
                    borderColor: tokens.border,
                    onTap: _sharing ? null : _shareTrophy,
                  ),
                ] else
                  VowlBentoButton(
                    label: context.tr('profile.practice_now', fallback: 'Practice Now'),
                    leadingIcon: Icons.play_arrow_rounded,
                    backgroundColor: indigoAccent,
                    onTap: _practiceNow,
                  ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(confettiController: _confetti, blastDirectionality: BlastDirectionality.explosive, numberOfParticles: 25, gravity: 0.14),
          ),
        ],
      ),
    );
  }
}
