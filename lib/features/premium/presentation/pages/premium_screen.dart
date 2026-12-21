import 'dart:async';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/services/in_app_purchase_service.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/payment_service.dart';
import 'package:vowl/core/utils/subscription_plans_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/premium/domain/entities/subscription_plan.dart';
import 'package:vowl/features/premium/presentation/utils/premium_checkout_helper.dart';
import 'package:vowl/features/premium/presentation/utils/premium_subscription_executor.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_active_pass_card.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_bento_header.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_checkout_dock.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_payment_method_card.dart';
import 'package:vowl/features/premium/presentation/widgets/widgets.dart';

export 'package:vowl/features/premium/presentation/utils/premium_checkout_helper.dart' show PaymentMethod;

/// Clean-Slate 2027 Swiss Bento Pro Subscription Paywall (`/premium`) (`<= 270` lines).
class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  static const List<SubscriptionPlan> _fallbackPlans = [
    SubscriptionPlan(id: 'weekly', name: 'Weekly', price: 49, oldPrice: 59, days: 7, tag: '', color: '#F43F5E', displayOrder: 0),
    SubscriptionPlan(id: 'monthly', name: 'Monthly', price: 129, oldPrice: 199, days: 30, tag: 'MOST POPULAR', color: '#6366F1', displayOrder: 1),
    SubscriptionPlan(id: 'yearly', name: 'Yearly', price: 999, oldPrice: 1799, days: 365, tag: 'BEST VALUE', color: '#10B981', displayOrder: 2),
  ];

  late final PaymentService? _paymentService = di.sl.isRegistered<PaymentService>() ? di.sl<PaymentService>() : null;
  late final ConfettiController _confetti = ConfettiController(duration: const Duration(seconds: 3));
  late final PremiumSubscriptionExecutor _executor;

  List<SubscriptionPlan> _plans = _fallbackPlans;
  int _selectedPlanIdx = 1;
  bool _hasPickedPlanManually = false;
  PaymentMethod _method = InAppPurchaseService.isUserInIndia ? PaymentMethod.razorpay : PaymentMethod.googlePlay;
  bool _showExtend = false;
  bool _isProcessing = false;
  bool _completed = false;
  bool? _success;
  bool _verifyingNotice = false;
  String? _errorMsg;
  String? _txnId;
  Timer? _timeout;

  HapticService? get _haptic => di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;
  AppLogger? get _logger => di.sl.isRegistered<AppLogger>() ? di.sl<AppLogger>() : null;

  @override
  void initState() {
    super.initState();
    _executor = PremiumSubscriptionExecutor(
      PremiumCheckoutHost(
        contextOf: () => context,
        isAlive: () => mounted,
        paymentService: _paymentService,
        logger: _logger,
        startTimeout: _startTimeout,
        cancelTimeout: _cancelTimeout,
        onSuccessCelebration: () {
          _haptic?.success();
          if (!VowlMotion.shouldReduceMotion(context)) _confetti.play();
          setState(() => _showExtend = false);
        },
        setStatus: ({bool? processing, bool? completed, bool? success, bool? verifying, String? error, String? txnId}) {
          if (!mounted) return;
          setState(() {
            if (processing != null) _isProcessing = processing;
            if (completed != null) _completed = completed;
            if (success != null || completed == false) _success = success;
            if (verifying != null) _verifyingNotice = verifying;
            _errorMsg = error;
            if (txnId != null) _txnId = txnId;
          });
        },
        showInfoToast: (m) => CustomSnackBar.show(context: context, message: m, type: CustomSnackBarType.info),
        hapticError: () => _haptic?.error(),
      ),
    );
    _paymentService?.init(
      onSuccess: _executor.handleRazorpaySuccess,
      onFailure: _executor.handleRazorpayFailure,
      onExternalWallet: (_) => _executor.handleExternalWallet(),
    );
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    if (context.read<AuthBloc>().state.user?.hasActivePremium == true && !_showExtend) return;
    if (!di.sl.isRegistered<SubscriptionPlansService>()) return;
    try {
      final fetched = await di.sl<SubscriptionPlansService>().fetchPlans();
      if (!mounted || fetched.isEmpty) return;
      var bestIdx = fetched.indexWhere((p) => p.tag.toUpperCase().contains('BEST') || p.tag.toUpperCase().contains('POPULAR'));
      if (bestIdx < 0) bestIdx = 0;
      setState(() {
        _plans = fetched;
        if (!_hasPickedPlanManually) _selectedPlanIdx = bestIdx;
        _selectedPlanIdx = _selectedPlanIdx.clamp(0, _plans.length - 1);
      });
    } catch (e) {
      _logger?.warning('Dynamic plans unavailable, keeping defaults: $e');
    }
  }

  void _startTimeout() {
    _timeout?.cancel();
    _timeout = Timer(const Duration(minutes: 2), () {
      if (!mounted || !_isProcessing) return;
      _haptic?.error();
      setState(() {
        _isProcessing = false;
        _completed = true;
        _success = false;
        _verifyingNotice = false;
        _errorMsg = context.tr('premium.error_timeout', fallback: 'Payment request timed out. Please try again.');
      });
    });
  }

  void _cancelTimeout() { _timeout?.cancel(); _timeout = null; }

  String? _googlePlayPrice(SubscriptionPlan plan, int index) {
    if (_method != PaymentMethod.googlePlay) return null;
    final id = InAppPurchaseService.getPremiumProductId(planId: plan.id, planName: plan.name, days: plan.days, index: index);
    return InAppPurchaseService.instance.products.where((p) => p.id == id).firstOrNull?.price;
  }

  @override
  void dispose() {
    _confetti.dispose();
    _cancelTimeout();
    final iap = InAppPurchaseService.instance;
    iap..onPurchaseSuccess = null..onPurchaseError = null..onPurchaseRestored = null..onPurchaseCanceled = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final roseAccent = context.isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C);
    final user = context.watch<AuthBloc>().state.user;
    final isPremium = user?.hasActivePremium ?? false;
    final showPlansFlow = !isPremium || _showExtend;
    final safeIdx = _selectedPlanIdx.clamp(0, _plans.length - 1);
    final selectedPlan = _plans[safeIdx];
    final priceLabel = _googlePlayPrice(selectedPlan, safeIdx) ??
        PremiumCheckoutHelper.formatCurrency(context, amount: selectedPlan.price, currency: selectedPlan.currency);

    return PopScope(
      canPop: !_isProcessing && !_completed,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isProcessing) {
          _cancelTimeout();
          _executor.cancelled = true;
          setState(() => _isProcessing = false);
          return;
        }
        if (_completed && _success == true) {
          if (context.canPop()) { context.pop(); } else { context.go(AppRouter.homeRoute); }
        } else {
          setState(() { _completed = false; _success = null; _verifyingNotice = false; _errorMsg = null; });
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  PremiumBentoHeader(
                    showRestore: showPlansFlow && _method == PaymentMethod.googlePlay,
                    isBusy: _isProcessing,
                    onRestore: () { _haptic?.selection(); _executor.restorePurchases(); },
                    onHaptic: () => _haptic?.selection(),
                  ),
                  Expanded(
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(16, 12, 16, showPlansFlow ? 20 : 28 + MediaQuery.paddingOf(context).bottom),
                          sliver: SliverList.list(
                            children: [
                              if (!isPremium && user?.premiumExpiryDate != null) ...[
                                VowlBentoCard(
                                  borderRadius: 12,
                                  borderColor: roseAccent,
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Icon(LucideIcons.alertCircle, size: 16, color: roseAccent),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          context.tr('premium.membership_expired_notice', args: [DateFormat.yMMMd().format(user!.premiumExpiryDate!.toLocal())], fallback: 'Pro expired on ${DateFormat.yMMMd().format(user.premiumExpiryDate!.toLocal())}. Renew below.'),
                                          softWrap: true,
                                          style: textTheme.labelSmall?.copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              if (!isPremium) ...[
                                const PremiumHero(),
                                const SizedBox(height: 12),
                              ] else if (user != null) ...[
                                PremiumActivePassCard(
                                  user: user,
                                  showExtendPlans: _showExtend,
                                  onToggleExtend: () { _haptic?.selection(); setState(() => _showExtend = !_showExtend); if (_showExtend) _loadPlans(); },
                                  onHaptic: () => _haptic?.selection(),
                                ),
                                if (_showExtend) const SizedBox(height: 12),
                              ],
                              if (showPlansFlow) ...[
                                for (int i = 0; i < _plans.length; i++)
                                  PremiumPlanCard(
                                    plan: _plans[i],
                                    isSelected: safeIdx == i,
                                    googlePlayPrice: _googlePlayPrice(_plans[i], i),
                                    onTap: () { _haptic?.selection(); setState(() { _hasPickedPlanManually = true; _selectedPlanIdx = i; }); },
                                  ),
                                if (InAppPurchaseService.isUserInIndia) ...[
                                  const SizedBox(height: 4),
                                  PremiumPaymentMethodCard(selected: _method, onChanged: (m) => setState(() => _method = m), onHaptic: () => _haptic?.selection()),
                                  const SizedBox(height: 12),
                                ],
                                const ModernFeatureBar(),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (showPlansFlow)
                    PremiumCheckoutDock(
                      priceLabel: priceLabel,
                      isProcessing: _isProcessing,
                      onContinue: () { _haptic?.heavy(); _executor.startPurchase(plan: selectedPlan, planIndex: safeIdx, method: _method); },
                      onHaptic: () => _haptic?.selection(),
                      logger: _logger,
                    ),
                ],
              ),
            ),
            if (_isProcessing)
              PremiumProcessingOverlay(onCancel: () { _cancelTimeout(); _executor.cancelled = true; setState(() => _isProcessing = false); }),
            if (_completed && _success == true)
              PremiumSuccessOverlay(
                transactionId: _txnId,
                onBeginAdventure: () {
                  _haptic?.selection();
                  if (context.canPop()) { context.pop(); } else { context.go(AppRouter.homeRoute); }
                },
              ),
            if (_completed && _success == false)
              PremiumFailureOverlay(
                errorMessage: _errorMsg,
                isVerifyingNotice: _verifyingNotice,
                transactionId: _txnId,
                onRetry: () {
                  _haptic?.selection();
                  setState(() { _completed = false; _success = null; _errorMsg = null; _verifyingNotice = false; });
                  _executor.startPurchase(plan: selectedPlan, planIndex: safeIdx, method: _method);
                },
                onCancel: () { _haptic?.selection(); setState(() { _completed = false; _success = null; _errorMsg = null; _verifyingNotice = false; }); },
              ),
            Align(alignment: Alignment.topCenter, child: ConfettiWidget(confettiController: _confetti, blastDirectionality: BlastDirectionality.explosive, numberOfParticles: 35, gravity: 0.12)),
          ],
        ),
      ),
    );
  }
}
