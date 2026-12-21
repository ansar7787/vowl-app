import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/presentation/widgets/premium_store_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/profile/domain/utils/coin_ledger_localizer.dart';

/// Native-dp Clean Swiss Bento bottom sheet for buying Hint Packs (`<= 235` lines).
class CoinHintPacksSheet extends StatefulWidget {
  final UserEntity user;

  const CoinHintPacksSheet({super.key, required this.user});

  static Future<void> show({
    required BuildContext context,
    required UserEntity user,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<EconomyBloc>(),
        child: CoinHintPacksSheet(user: user),
      ),
    );
  }

  @override
  State<CoinHintPacksSheet> createState() => _CoinHintPacksSheetState();
}

class _CoinHintPacksSheetState extends State<CoinHintPacksSheet> {
  CoinHintPackOption? _selectedPack;

  void _haptic({bool heavy = false}) {
    try {
      if (!di.sl.isRegistered<HapticService>()) return;
      heavy ? di.sl<HapticService>().heavy() : di.sl<HapticService>().selection();
    } catch (_) {}
  }

  void _confirmPurchase() {
    final pack = _selectedPack;
    if (pack == null || widget.user.coins < pack.cost) return;
    _haptic(heavy: true);
    context.read<EconomyBloc>().add(
      EconomyPurchaseHintRequested(pack.cost, hintAmount: pack.hints),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final roseAccent = isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);
    final fmt = NumberFormat.decimalPattern();
    final selected = _selectedPack;
    final canAfford = selected != null && widget.user.coins >= selected.cost;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('economy.hint_store', fallback: 'Hint Packs'),
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: tokens.bentoCompartment,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const VowlCoinIcon(size: 13),
                      const SizedBox(width: 4),
                      Text(
                        fmt.format(widget.user.coins),
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: tokens.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            VowlBentoCard(
              borderRadius: 16,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < CoinLedgerLocalizer.hintPacks.length; i++) ...[
                    if (i > 0) Divider(height: 1, thickness: 1, color: tokens.divider),
                    _HintTierRow(
                      pack: CoinLedgerLocalizer.hintPacks[i],
                      isSelected: _selectedPack == CoinLedgerLocalizer.hintPacks[i],
                      affordable: widget.user.coins >= CoinLedgerLocalizer.hintPacks[i].cost,
                      indigoAccent: indigoAccent,
                      amberAccent: amberAccent,
                      onTap: () {
                        _haptic();
                        setState(() => _selectedPack = CoinLedgerLocalizer.hintPacks[i]);
                      },
                    ),
                  ],
                ],
              ),
            ),
            if (selected != null) ...[
              const SizedBox(height: 12),
              if (canAfford)
                VowlBentoButton(
                  label: 'Confirm · ${fmt.format(selected.cost)} Coins',
                  backgroundColor: indigoAccent,
                  onTap: _confirmPurchase,
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      context.tr(
                        'economy.insufficient_coins',
                        fallback: 'Not enough coins for this pack.',
                      ),
                      textAlign: TextAlign.center,
                      style: textTheme.labelSmall?.copyWith(
                        color: roseAccent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    VowlBentoButton(
                      label: context.tr('economy.buy_coins', fallback: 'Buy Coin Packs'),
                      backgroundColor: amberAccent,
                      onTap: () {
                        Navigator.pop(context);
                        PremiumStoreBottomSheet.show(context: context);
                      },
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HintTierRow extends StatelessWidget {
  final CoinHintPackOption pack;
  final bool isSelected;
  final bool affordable;
  final Color indigoAccent;
  final Color amberAccent;
  final VoidCallback onTap;

  const _HintTierRow({
    required this.pack,
    required this.isSelected,
    required this.affordable,
    required this.indigoAccent,
    required this.amberAccent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final perHint = (pack.cost / pack.hints).round();
    final title = pack.hints == 1 ? '1 Hint' : '${pack.hints} Hints';

    return Material(
      color: isSelected ? tokens.brandTint : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.lightbulb_rounded, size: 18, color: indigoAccent),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(title, style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary)),
                          if (pack.isBest)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(color: amberAccent, borderRadius: BorderRadius.circular(4)),
                              child: Text('BEST', style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: Colors.white)),
                            ),
                        ],
                      ),
                      Text('$perHint coins / hint', style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const VowlCoinIcon(size: 14),
                const SizedBox(width: 4),
                Text(
                  NumberFormat.decimalPattern().format(pack.cost),
                  style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w900, color: affordable ? tokens.textPrimary : tokens.textDisabled, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
