import 'dart:async';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/presentation/widgets/premium_store_executor.dart';
import 'package:vowl/core/presentation/widgets/premium_store_header.dart';
import 'package:vowl/core/presentation/widgets/premium_store_pack_card.dart';
import 'package:vowl/core/services/in_app_purchase_service.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/coin_packs_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/payment_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/premium/presentation/utils/premium_checkout_helper.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_failure_overlay.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_payment_method_card.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_processing_overlay.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_success_overlay.dart';

/// Clean-Slate 2027 Swiss Bento Coin & Key Packs Store Sheet (`<= 240` lines).
class PremiumStoreBottomSheet extends StatefulWidget {
  const PremiumStoreBottomSheet({super.key});

  static Future<void> show({required BuildContext context}) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const PremiumStoreBottomSheet(),
    );
  }

  @override
  State<PremiumStoreBottomSheet> createState() => _PremiumStoreBottomSheetState();
}

class _PremiumStoreBottomSheetState extends State<PremiumStoreBottomSheet> {
  static const List<CoinPack> _fallbackPacks = [
    CoinPack(id: 'starter_pack', titleKey: 'store.starter_pack', titleFallback: 'Starter Pack', coins: 500, keys: 0, price: 9, iconName: 'monetization_on_rounded', colorHex: '#F59E0B', displayOrder: 1),
    CoinPack(id: 'explorer_pack', titleKey: 'store.explorer_pack', titleFallback: 'Explorer Pack', coins: 1200, keys: 2, price: 19, iconName: 'explore_rounded', colorHex: '#6366F1', displayOrder: 2),
    CoinPack(id: 'master_pack', titleKey: 'store.master_pack', titleFallback: 'Master Pack', coins: 4000, keys: 8, price: 29, iconName: 'diamond_rounded', colorHex: '#EC4899', isBestValue: true, displayOrder: 3),
  ];

  late final PaymentService? _paymentService = di.sl.isRegistered<PaymentService>() ? di.sl<PaymentService>() : null;
  late final ConfettiController _confetti = ConfettiController(duration: const Duration(seconds: 3));
  late final PremiumStoreExecutor _executor;

  List<CoinPack> _packs = _fallbackPacks;
  bool _isLoadingPacks = true;
  bool _useGooglePlay = InAppPurchaseService.shouldUseIAP;
  bool _isProcessing = false;
  bool _completed = false;
  bool _success = false;
  bool _verifying = false;
  CoinPack? _pendingPack;
  CoinPack? _creditedPack;
  String? _errorMsg;
  String? _txnId;
  Timer? _timeout;

  HapticService? get _haptic => di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;
  AppLogger? get _logger => di.sl.isRegistered<AppLogger>() ? di.sl<AppLogger>() : null;

  @override
  void initState() {
    super.initState();
    _executor = PremiumStoreExecutor(
      StoreCheckoutHost(
        contextOf: () => context,
        isAlive: () => mounted,
        paymentService: _paymentService,
        logger: _logger,
        startTimeout: _startTimeout,
        cancelTimeout: _cancelTimeout,
        setBusy: ({bool? processing, CoinPack? pending}) {
          if (!mounted) return;
          setState(() { if (processing != null) _isProcessing = processing; _pendingPack = pending; });
        },
        onPurchaseSuccess: (pack, txnId) {
          _haptic?.success();
          if (di.sl.isRegistered<SoundService>()) di.sl<SoundService>().playCoinSparkle();
          if (!VowlMotion.shouldReduceMotion(context)) _confetti.play();
          if (!mounted) return;
          setState(() { _isProcessing = false; _pendingPack = null; _completed = true; _success = true; _verifying = false; _creditedPack = pack; _txnId = txnId; });
        },
        onPurchaseFailure: (msg, {bool verifying = false, String? txnId}) {
          _haptic?.error();
          if (!mounted) return;
          setState(() { _isProcessing = false; _pendingPack = null; _completed = true; _success = false; _verifying = verifying; _errorMsg = msg; _txnId = txnId; });
        },
      ),
    );
    _paymentService?.init(
      onSuccess: _executor.handleRazorpaySuccess,
      onFailure: _executor.handleRazorpayFailure,
      onExternalWallet: (_) => _executor.host.onPurchaseFailure(
        context.tr('premium.external_wallet_info', fallback: 'External wallet selected. Items will arrive shortly.'),
        verifying: true,
      ),
    );
    _loadPacks();
  }

  Future<void> _loadPacks() async {
    try {
      var loaded = di.sl.isRegistered<CoinPacksService>() ? await di.sl<CoinPacksService>().fetchPacks() : _fallbackPacks;
      if (loaded.isEmpty) loaded = _fallbackPacks;
      if (mounted) setState(() { _packs = loaded; _isLoadingPacks = false; });
    } catch (_) {
      if (mounted) setState(() { _packs = _fallbackPacks; _isLoadingPacks = false; });
    }
  }

  void _startTimeout() {
    _timeout?.cancel();
    _timeout = Timer(const Duration(minutes: 2), () {
      if (mounted && _isProcessing) {
        _executor.host.onPurchaseFailure(context.tr('premium.error_timeout', fallback: 'Payment request timed out. Please try again.'));
      }
    });
  }

  void _cancelTimeout() { _timeout?.cancel(); _timeout = null; }

  String _priceLabel(CoinPack pack, int index) {
    if (!_useGooglePlay) return pack.priceString;
    final id = InAppPurchaseService.getCoinPackProductId(packId: pack.id, coins: pack.coins, index: index);
    return InAppPurchaseService.instance.products.where((p) => p.id == id).firstOrNull?.price ?? '...';
  }

  @override
  void dispose() {
    _cancelTimeout();
    _confetti.dispose();
    final iap = InAppPurchaseService.instance;
    iap.onPurchaseSuccess = null;
    iap.onPurchaseError = null;
    iap.onPurchaseCanceled = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final user = context.watch<AuthBloc>().state.user;
    final isPremium = user?.hasActivePremium ?? false;

    return PopScope(
      canPop: !_isProcessing && !_completed,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isProcessing) {
          _cancelTimeout();
          _executor.cancelled = true;
          setState(() { _isProcessing = false; _pendingPack = null; });
        } else if (_completed) {
          setState(() { _completed = false; _success = false; _errorMsg = null; _verifying = false; });
        }
      },
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
        decoration: BoxDecoration(color: tokens.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(20)), border: Border(top: BorderSide(color: tokens.border))),
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 20 + MediaQuery.paddingOf(context).bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PremiumStoreHeader(coins: user?.coins ?? 0, keys: user?.keys ?? 0, isBusy: _isProcessing, onClose: () => Navigator.pop(context)),
                  const SizedBox(height: 12),
                  if (_isLoadingPacks)
                    for (int i = 0; i < 3; i++) Container(height: 68, margin: const EdgeInsets.only(bottom: 10), decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(16), border: Border.all(color: tokens.border)))
                  else
                    for (int i = 0; i < _packs.length; i++)
                      PremiumStorePackCard(
                        pack: _packs[i],
                        priceLabel: _priceLabel(_packs[i], i),
                        isDisabled: _isProcessing,
                        isThisProcessing: _isProcessing && _pendingPack?.id == _packs[i].id,
                        onTap: () { _haptic?.selection(); _executor.startCheckout(pack: _packs[i], packIndex: i, useGooglePlay: _useGooglePlay); },
                      ),
                  PremiumPaymentMethodCard(
                    selected: _useGooglePlay ? PaymentMethod.googlePlay : PaymentMethod.razorpay,
                    onChanged: (m) => setState(() => _useGooglePlay = m == PaymentMethod.googlePlay),
                    onHaptic: () => _haptic?.selection(),
                  ),
                  if (InAppPurchaseService.isUserInIndia) const SizedBox(height: 10),
                  PremiumStoreProFooter(
                    isPremium: isPremium,
                    isBusy: _isProcessing,
                    onGoPro: () { _haptic?.selection(); final r = GoRouter.of(context); Navigator.pop(context); r.push(AppRouter.premiumRoute); },
                    onHaptic: () => _haptic?.selection(),
                    logger: _logger,
                  ),
                ],
              ),
            ),
            if (_isProcessing) PremiumProcessingOverlay(onCancel: () { _cancelTimeout(); _executor.cancelled = true; setState(() { _isProcessing = false; _pendingPack = null; }); }),
            if (_completed && _success)
              PremiumSuccessOverlay(
                title: context.tr('store.purchase_success_title', fallback: 'SUPPLIES CREDITED'),
                subtitle: _creditedPack == null ? null : '+${NumberFormat.decimalPattern().format(_creditedPack!.coins)} Coins${_creditedPack!.keys > 0 ? ' + ${_creditedPack!.keys} Keys' : ''} added!',
                buttonLabel: context.tr('common.done', fallback: 'Done'),
                transactionId: _txnId,
                onBeginAdventure: () { _haptic?.selection(); Navigator.pop(context); },
              ),
            if (_completed && !_success)
              PremiumFailureOverlay(
                errorMessage: _errorMsg,
                isVerifyingNotice: _verifying,
                transactionId: _txnId,
                onRetry: () {
                  final last = _executor.lastAttemptedPack;
                  setState(() { _completed = false; _errorMsg = null; _verifying = false; });
                  if (last != null) _executor.startCheckout(pack: last, packIndex: _packs.indexOf(last), useGooglePlay: _useGooglePlay);
                },
                onCancel: () => setState(() { _completed = false; _errorMsg = null; _verifying = false; }),
              ),
            Align(alignment: Alignment.topCenter, child: ConfettiWidget(confettiController: _confetti, blastDirectionality: BlastDirectionality.explosive, numberOfParticles: 30, gravity: 0.12)),
          ],
        ),
      ),
    );
  }
}
