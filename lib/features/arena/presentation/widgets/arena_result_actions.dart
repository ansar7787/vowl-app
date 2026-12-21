import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/social_share/domain/entities/share_card_data.dart';
import 'package:vowl/features/social_share/presentation/widgets/share_card_preview_modal.dart';

/// Post-match Rewarded Ad CTA + Share/Rematch/Done action dock for
/// [ArenaResultDialog].
class ArenaPostMatchAdButton extends StatefulWidget {
  final int bonusCoins;
  final bool isRecovery;
  final bool initiallyClaimed;
  final Future<int?> Function() onWatchAd;

  const ArenaPostMatchAdButton({
    super.key,
    required this.bonusCoins,
    required this.isRecovery,
    this.initiallyClaimed = false,
    required this.onWatchAd,
  });

  @override
  State<ArenaPostMatchAdButton> createState() => _ArenaPostMatchAdButtonState();
}

class _ArenaPostMatchAdButtonState extends State<ArenaPostMatchAdButton> {
  bool _isBusy = false;
  late bool _isClaimed = widget.initiallyClaimed;
  int? _earnedAmount;

  Future<void> _handleTap() async {
    if (_isBusy || _isClaimed) return;
    setState(() => _isBusy = true);
    int? earned;
    try {
      earned = await widget.onWatchAd();
    } catch (_) {
      earned = null;
    }
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      if (earned != null && earned > 0) {
        _isClaimed = true;
        _earnedAmount = earned;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final goldAccent = context.isDark
        ? AppColors.amber400
        : AppColors.amber600;
    final amount = _earnedAmount ?? widget.bonusCoins;

    if (_isClaimed) {
      return VowlBentoCard(
        borderRadius: 14,
        backgroundColor: tokens.successContainer,
        borderColor: tokens.success.withValues(alpha: 0.40),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.checkCircle2, size: 17, color: tokens.success),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Bonus Claimed (+$amount coins)',
                softWrap: true,
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.success,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final isRecovery = widget.isRecovery;
    final title = isRecovery ? 'Get $amount Coins Back' : 'Double Coins';

    return VowlBentoCard(
      onTap: _isBusy ? null : _handleTap,
      borderRadius: 14,
      backgroundColor: isRecovery ? tokens.rewardContainer : tokens.success,
      borderColor: isRecovery
          ? goldAccent.withValues(alpha: 0.45)
          : tokens.success,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          _isBusy
              ? VowlMicroLoader(
                  size: 18,
                  color: isRecovery ? goldAccent : Colors.white,
                )
              : Icon(
                  Icons.play_circle_filled_rounded,
                  size: 20,
                  color: isRecovery ? goldAccent : Colors.white,
                ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              softWrap: true,
              style: textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: isRecovery ? tokens.textPrimary : Colors.white,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isRecovery
                  ? goldAccent
                  : Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const VowlCoinIcon(size: 12),
                const SizedBox(width: 4),
                Text(
                  '+$amount',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pinned bottom Rematch + Share + Done dock for [ArenaResultDialog].
class ArenaResultActionsDock extends StatelessWidget {
  final bool isWinner;
  final bool isDraw;
  final String myName;
  final String? myPhotoUrl;
  final int myScore;
  final int rivalScore;
  final String rivalName;
  final String roomCode;
  final int payoutCoins;
  final bool isAiRival;
  final VoidCallback onRematch;
  final VoidCallback onClose;

  const ArenaResultActionsDock({
    super.key,
    required this.isWinner,
    required this.isDraw,
    required this.myName,
    this.myPhotoUrl,
    required this.myScore,
    required this.rivalScore,
    required this.rivalName,
    required this.roomCode,
    required this.payoutCoins,
    required this.isAiRival,
    required this.onRematch,
    required this.onClose,
  });

  void _shareResult(BuildContext context) {
    final code = roomCode.isNotEmpty ? roomCode : 'VOWL';
    final effectiveRival = rivalName.isNotEmpty ? rivalName : 'Challenger';
    final shareData = isWinner
        ? ShareCardData.fromArenaVictory(
            userName: myName,
            userPhotoUrl: myPhotoUrl,
            myScore: myScore,
            rivalScore: rivalScore,
            rivalName: effectiveRival,
            roomCode: code,
            payoutCoins: payoutCoins,
            isAiRival: isAiRival,
          )
        : (isDraw
              ? ShareCardData.fromArenaDraw(
                  userName: myName,
                  userPhotoUrl: myPhotoUrl,
                  myScore: myScore,
                  rivalScore: rivalScore,
                  rivalName: effectiveRival,
                  roomCode: code,
                  payoutCoins: payoutCoins,
                  isAiRival: isAiRival,
                )
              : ShareCardData.fromArenaDefeat(
                  userName: myName,
                  userPhotoUrl: myPhotoUrl,
                  myScore: myScore,
                  rivalScore: rivalScore,
                  rivalName: effectiveRival,
                  roomCode: code,
                  payoutCoins: payoutCoins,
                  isAiRival: isAiRival,
                ));
    ShareCardPreviewModal.show(context: context, data: shareData);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final brandAccent = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VowlBentoButton(
          label: 'Rematch (30 coins)',
          leadingIcon: LucideIcons.swords,
          minHeight: 48,
          backgroundColor: AppColors.indigo600,
          foregroundColor: Colors.white,
          onTap: onRematch,
        ),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: VowlBentoButton(
                  label: 'Share',
                  leadingIcon: LucideIcons.share2,
                  minHeight: 44,
                  backgroundColor: tokens.brandTint,
                  foregroundColor: brandAccent,
                  borderColor: brandAccent.withValues(alpha: 0.30),
                  onTap: () => _shareResult(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: VowlBentoButton(
                  label: 'Done',
                  minHeight: 44,
                  backgroundColor: tokens.bentoCompartment,
                  foregroundColor: tokens.textPrimary,
                  borderColor: tokens.border,
                  onTap: onClose,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
