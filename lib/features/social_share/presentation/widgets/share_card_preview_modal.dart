import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/features/social_share/domain/entities/share_card_data.dart';
import 'package:vowl/features/social_share/presentation/widgets/milestone_share_card_widget.dart';
import 'package:vowl/features/social_share/services/social_share_rasterizer.dart';

/// Clean-White Swiss Bento modal preview & Story share trigger.
class ShareCardPreviewModal extends StatefulWidget {
  final ShareCardData data;

  const ShareCardPreviewModal({super.key, required this.data});

  static Future<void> show({
    required BuildContext context,
    required ShareCardData data,
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      builder: (_) => ShareCardPreviewModal(data: data),
    );
  }

  @override
  State<ShareCardPreviewModal> createState() => _ShareCardPreviewModalState();
}

class _ShareCardPreviewModalState extends State<ShareCardPreviewModal> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _isSharing = false;

  String _composeShareText() {
    final d = widget.data;
    if (d.type == ShareCardType.arenaVictory) {
      return '⚔️ I just won a 1v1 English Duel on Vowl with ${d.myScore ?? 0} points!\n'
          'Challenge me in the 1v1 Arena:\n${AppUrls.baseDomain}';
    }
    if (d.type == ShareCardType.arenaDefeat) {
      final rival = d.rivalName ?? 'a rival';
      return '⚔️ Battled $rival in a 1v1 English Duel on Vowl (${d.myScore ?? 0} vs ${d.rivalScore ?? 0} pts)!\n'
          'Think you can beat me on Vowl?\n${AppUrls.baseDomain}';
    }
    if (d.type == ShareCardType.arenaDraw) {
      final rival = d.rivalName ?? 'a rival';
      return '⚔️ Dead-even draw against $rival in a 1v1 English Duel on Vowl (${d.myScore ?? 0} pts)!\n'
          '${AppUrls.baseDomain}';
    }
    if (d.type == ShareCardType.arenaInvite) {
      final code = d.roomCode ?? 'VOWL';
      return "⚔️ You've been challenged to a 1v1 English Duel on Vowl!\nRoom Code: $code\n"
          'Winner takes 50 Coins + 5 XP!\n${AppUrls.duel(code)}';
    }
    if (d.type == ShareCardType.referral) {
      final code = d.referralCode ?? '';
      return '🚀 Join me on Vowl to level up your English skills!\n'
          'Use invite code $code for 100 Bonus Coins + Free VIP:\n${AppUrls.invite(code)}';
    }
    final code = d.referralCode?.trim();
    final hasRef = code != null && code.isNotEmpty;
    final inviteCopy = hasRef
        ? 'Join me on Vowl using code $code to claim 100 Bonus Coins & Free VIP!'
        : 'Leveling up my English skills on Vowl!';
    final headline = d.title.toLowerCase().contains('vowl')
        ? d.title
        : '${d.title} on Vowl';
    return '🏆 $headline!\n$inviteCopy\n${AppUrls.baseDomain}';
  }

  Future<void> _handleShare() async {
    setState(() => _isSharing = true);
    await SocialShareRasterizer.captureAndShare(
      boundaryKey: _boundaryKey,
      shareText: _composeShareText(),
      subject: widget.data.title,
    );
    if (mounted) setState(() => _isSharing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(LucideIcons.x, color: Colors.white, size: 24),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: RepaintBoundary(
                key: _boundaryKey,
                child: MilestoneShareCardWidget(data: widget.data),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 340,
              child: VowlBentoButton(
                label: _isSharing
                    ? 'Generating Image...'
                    : 'Share Card to Stories / WhatsApp',
                leadingIcon: _isSharing ? null : LucideIcons.share2,
                loadingChild: _isSharing
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          VowlMicroLoader(size: 16, color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            'Generating Image...',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      )
                    : null,
                borderRadius: 14,
                minHeight: 50,
                onTap: _isSharing ? null : _handleShare,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
