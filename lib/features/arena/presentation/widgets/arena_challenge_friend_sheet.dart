import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean Swiss Bento bottom sheet for either creating a Private Duel Room or
/// entering a challenger's Room Code (with smart clipboard auto-detect).
class ArenaChallengeFriendSheet extends StatefulWidget {
  final Future<void> Function() onCreateRoom;
  final Future<String?> Function(String rawCode) onJoinRoom;
  final String? Function(String raw) extractCode;

  const ArenaChallengeFriendSheet({
    super.key,
    required this.onCreateRoom,
    required this.onJoinRoom,
    required this.extractCode,
  });

  @override
  State<ArenaChallengeFriendSheet> createState() =>
      _ArenaChallengeFriendSheetState();
}

class _ArenaChallengeFriendSheetState extends State<ArenaChallengeFriendSheet> {
  final TextEditingController _controller = TextEditingController();
  String? _clipboardCandidate;
  String? _errorText;
  bool _isCreating = false;
  bool _isJoining = false;

  @override
  void initState() {
    super.initState();
    _readClipboard();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _readClipboard() async {
    try {
      final clip = await Clipboard.getData(Clipboard.kTextPlain);
      final raw = clip?.text;
      if (raw == null || raw.trim().isEmpty || !mounted) return;
      final extracted = widget.extractCode(raw);
      if (extracted != null &&
          extracted.length >= 4 &&
          extracted.length <= 16 &&
          !extracted.contains(' ')) {
        setState(() => _clipboardCandidate = extracted);
      }
    } catch (_) {}
  }

  Future<void> _handleCreate() async {
    if (_isCreating || _isJoining) return;
    setState(() {
      _isCreating = true;
      _errorText = null;
    });
    await widget.onCreateRoom();
    if (mounted) setState(() => _isCreating = false);
  }

  Future<void> _handleJoin() async {
    if (_isCreating || _isJoining) return;
    final code = widget.extractCode(_controller.text) ?? '';
    if (code.isEmpty) {
      setState(() => _errorText = 'Please enter a room code.');
      return;
    }
    setState(() {
      _isJoining = true;
      _errorText = null;
    });
    final error = await widget.onJoinRoom(code);
    if (!mounted) return;
    setState(() {
      _isJoining = false;
      _errorText = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandAccent = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: tokens.brandTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(LucideIcons.users, size: 18, color: brandAccent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('arena.friend_room_title', fallback: 'Friend Room'),
                        softWrap: true,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                      Text(
                        '30 entry · +50 win +5 XP',
                        softWrap: true,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            VowlBentoButton(
              label: context.tr(
                'arena.create_invite_room',
                fallback: 'Create Invite Link',
              ),
              leadingIcon: LucideIcons.send,
              minHeight: 46,
              backgroundColor: AppColors.indigo600,
              foregroundColor: Colors.white,
              loadingChild: _isCreating
                  ? const VowlMicroLoader(size: 16, color: Colors.white)
                  : null,
              onTap: _isCreating || _isJoining ? null : _handleCreate,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: Divider(height: 1, color: tokens.divider)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'OR JOIN CODE',
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: tokens.textTertiary,
                    ),
                  ),
                ),
                Expanded(child: Divider(height: 1, color: tokens.divider)),
              ],
            ),
            const SizedBox(height: 12),
            if (_clipboardCandidate != null && _controller.text.isEmpty) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() {
                    _controller.text = _clipboardCandidate!;
                    _errorText = null;
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.brandTint,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: brandAccent.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.clipboardPaste,
                          size: 13,
                          color: brandAccent,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Paste "$_clipboardCandidate"',
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: brandAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            TextField(
              controller: _controller,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => _handleJoin(),
              onChanged: (_) => setState(() => _errorText = null),
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
                color: tokens.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                hintText: 'e.g. VOWL-DUEL-482913',
                hintStyle: textTheme.bodySmall?.copyWith(
                  color: tokens.textTertiary,
                ),
                prefixIcon: Icon(
                  LucideIcons.keyRound,
                  size: 16,
                  color: brandAccent,
                ),
                filled: true,
                fillColor: tokens.bentoCompartment,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: tokens.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: tokens.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: brandAccent, width: 1.5),
                ),
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 12),
            VowlBentoButton(
              label: context.tr(
                'arena.enter_duel_cta',
                fallback: 'Join Match (30 coins)',
              ),
              minHeight: 46,
              backgroundColor: tokens.bentoCompartment,
              foregroundColor: brandAccent,
              borderColor: brandAccent.withValues(alpha: 0.35),
              loadingChild: _isJoining
                  ? VowlMicroLoader(size: 16, color: brandAccent)
                  : null,
              onTap: _isCreating || _isJoining ? null : _handleJoin,
            ),
          ],
        ),
      ),
    );
  }
}
