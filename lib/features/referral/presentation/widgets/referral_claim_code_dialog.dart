import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Clean Swiss Bento modal dialog for redeeming a friend's invite code.
class ReferralClaimCodeDialog extends StatefulWidget {
  final ValueChanged<String> onClaim;
  final bool isLoading;
  final String? errorMessage;
  final String? initialCode;

  const ReferralClaimCodeDialog({
    super.key,
    required this.onClaim,
    this.isLoading = false,
    this.errorMessage,
    this.initialCode,
  });

  @override
  State<ReferralClaimCodeDialog> createState() =>
      _ReferralClaimCodeDialogState();
}

class _ReferralClaimCodeDialogState extends State<ReferralClaimCodeDialog> {
  late final TextEditingController _controller;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialCode ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isLoading) return;
    final code = _controller.text.trim();
    if (code.isEmpty) {
      setState(() => _validationError = 'Please enter an invite code.');
      return;
    }
    setState(() => _validationError = null);
    widget.onClaim(code);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final displayError = widget.errorMessage ?? _validationError;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackActions =
        MediaQuery.sizeOf(context).width < 340 || textScale >= 1.35;

    final cancelButton = VowlBentoButton(
      label: 'Cancel',
      minHeight: 44,
      backgroundColor: tokens.bentoCompartment,
      foregroundColor: tokens.textPrimary,
      borderColor: tokens.border,
      onTap: widget.isLoading ? null : () => Navigator.of(context).pop(),
    );

    final applyButton = VowlBentoButton(
      label: 'Apply Code',
      minHeight: 44,
      backgroundColor: AppColors.indigo600,
      foregroundColor: Colors.white,
      loadingChild: widget.isLoading
          ? const VowlMicroLoader(size: 16, color: Colors.white)
          : null,
      onTap: widget.isLoading ? null : _submit,
    );

    return PopScope(
      canPop: !widget.isLoading,
      child: Dialog(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: tokens.border, width: 1.0),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tokens.brandTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: brandAccent.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Icon(LucideIcons.ticket, size: 18, color: brandAccent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Enter Invite Code',
                          softWrap: true,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Unlock +100 Coins & 1 Day VIP.',
                          softWrap: true,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (_) {
                  if (_validationError != null) {
                    setState(() => _validationError = null);
                  }
                },
                onSubmitted: (_) => _submit(),
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: tokens.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  hintText: 'e.g. VOWL-ALEX892',
                  hintStyle: textTheme.bodyMedium?.copyWith(
                    color: tokens.textTertiary,
                    letterSpacing: 0.4,
                  ),
                  prefixIcon: Icon(LucideIcons.tag, size: 16, color: brandAccent),
                  filled: true,
                  fillColor: tokens.bentoCompartment,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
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
              if (displayError != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: tokens.error.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    displayError,
                    softWrap: true,
                    style: textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              if (stackActions) ...[
                applyButton,
                const SizedBox(height: 8),
                cancelButton,
              ] else
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: cancelButton),
                      const SizedBox(width: 10),
                      Expanded(child: applyButton),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
