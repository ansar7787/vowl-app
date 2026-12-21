import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Strips non-digits and isolates a clean 10-digit Indian phone number.
class IndiaPhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('91') && digits.length > 10) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0') && digits.length > 10) {
      digits = digits.substring(1);
    }
    if (digits.length > 10) digits = digits.substring(0, 10);
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}

/// Clean-White Swiss Bento sheet capturing a 10-digit UPI payment mobile number.
class ContactPhoneBottomSheet extends StatefulWidget {
  const ContactPhoneBottomSheet({super.key});

  static Future<String?> show(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ContactPhoneBottomSheet(),
    );
  }

  @override
  State<ContactPhoneBottomSheet> createState() =>
      _ContactPhoneBottomSheetState();
}

class _ContactPhoneBottomSheetState extends State<ContactPhoneBottomSheet> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.length == 10) Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final count = _controller.text.trim().length;
    final isValid = count == 10;
    final validColor = tokens.success;
    final brandColor = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: tokens.border, width: 1.0),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, viewInsets + 16),
          physics: const ClampingScrollPhysics(),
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
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tokens.brandTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: brandColor.withValues(alpha: 0.35)),
                    ),
                    child: Icon(Icons.phone_android_rounded, color: brandColor, size: 21),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('premium.contact_prompt_title', fallback: 'UPI & Payment Mobile Number'),
                          softWrap: true,
                          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tr('premium.contact_prompt_subtitle', fallback: 'Razorpay requires your phone number for UPI routing and receipts.'),
                          softWrap: true,
                          style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.tr('premium.mobile_label', fallback: 'Mobile Number'),
                    style: textTheme.labelMedium?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w700),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isValid ? tokens.successContainer : tokens.bentoCompartment,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: isValid ? validColor.withValues(alpha: 0.4) : tokens.border),
                    ),
                    child: Text(
                      '$count/10',
                      style: textTheme.labelSmall?.copyWith(
                        color: isValid ? validColor : tokens.textSecondary,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                focusNode: _focusNode,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                autofocus: true,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, IndiaPhoneInputFormatter()],
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                  letterSpacing: 1.0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: tokens.bentoCompartment,
                  prefixIcon: Icon(Icons.phone_android_rounded, color: isValid ? brandColor : tokens.textTertiary, size: 20),
                  prefixText: '+91  ',
                  prefixStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                  hintText: 'Enter 10-digit number',
                  hintStyle: textTheme.bodyMedium?.copyWith(color: tokens.textTertiary),
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          tooltip: context.tr('common.clear', fallback: 'Clear'),
                          icon: Icon(Icons.cancel_rounded, size: 18, color: tokens.textTertiary),
                          onPressed: () {
                            _controller.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: tokens.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: isValid ? validColor : tokens.border, width: isValid ? 1.5 : 1.0)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: brandColor, width: 1.6)),
                ),
              ),
              const SizedBox(height: 16),
              VowlBentoButton(
                label: context.tr('premium.continue_to_payment', fallback: 'Proceed to Payment Options'),
                backgroundColor: isValid ? AppColors.indigo600 : tokens.bentoCompartment,
                foregroundColor: isValid ? Colors.white : tokens.textTertiary,
                onTap: isValid ? _submit : null,
              ),
              const SizedBox(height: 6),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(''),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
                  child: Text(
                    context.tr('common.skip', fallback: 'Skip and enter inside payment gateway'),
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w600),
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
