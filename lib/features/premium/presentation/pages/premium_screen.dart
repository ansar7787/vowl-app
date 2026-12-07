import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/illustration_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'dart:async';
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/payment_service.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:confetti/confetti.dart';
import 'package:vowl/core/utils/subscription_plans_service.dart';
import 'package:vowl/features/premium/domain/entities/subscription_plan.dart';
import 'package:vowl/features/premium/presentation/widgets/widgets.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:vowl/core/services/in_app_purchase_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vowl/core/presentation/widgets/contact_phone_bottom_sheet.dart';

/// Available payment billing gateways supported by the application.
enum PaymentMethod { razorpay, googlePlay }

/// Monetization subscription paywall screen showcasing VIP benefits,
/// tiered subscription plans (Weekly, Monthly, Yearly), localized pricing,
/// and payment gateways (Razorpay in India, Google Play Billing internationally).
class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  late final PaymentService? _paymentService =
      di.sl.isRegistered<PaymentService>() ? di.sl<PaymentService>() : null;
  int _selectedPlanIndexVal = 0;
  bool _isProcessingVal = false;
  bool _paymentCompletedVal = false;
  PaymentMethod _selectedPaymentMethod = PaymentMethod.razorpay;
  bool _showExtendPlans = false;
  bool? _paymentSuccessVal;
  bool _isVerifyingNoticeVal = false;
  bool _isCancelledVal = false;
  String? _errorMessageVal;
  String? _transactionIdVal;
  Timer? _paymentTimeout;
  late ConfettiController _confettiController;

  static const List<SubscriptionPlan> _fallbackPlans = [
    SubscriptionPlan(
      id: 'weekly',
      name: 'Weekly',
      price: 49.0,
      oldPrice: 59.0,
      days: 7,
      tag: '',
      color: '#F43F5E',
      displayOrder: 0,
    ),
    SubscriptionPlan(
      id: 'monthly',
      name: 'Monthly',
      price: 129.0,
      oldPrice: 199.0,
      days: 30,
      tag: 'MOST POPULAR',
      color: '#6366F1',
      displayOrder: 1,
    ),
    SubscriptionPlan(
      id: 'yearly',
      name: 'Yearly',
      price: 999.0,
      oldPrice: 1799.0,
      days: 365,
      tag: 'BEST VALUE',
      color: '#10B981',
      displayOrder: 2,
    ),
  ];

  List<SubscriptionPlan> _activePlansVal = _fallbackPlans;

  HapticService? get _haptic =>
      di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;

  AppLogger? get _logger =>
      di.sl.isRegistered<AppLogger>() ? di.sl<AppLogger>() : null;

  /// Triggers a UI rebuild. Uses setState instead of an orphaned ValueNotifier
  /// that nothing in the widget tree was listening to.
  void _updateState() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    if (!InAppPurchaseService.isUserInIndia) {
      _selectedPaymentMethod = PaymentMethod.googlePlay;
    }
    _paymentService?.init(
      onSuccess: _handlePaymentSuccess,
      onFailure: _handlePaymentFailure,
      onExternalWallet: _handleExternalWallet,
    );
    _loadDynamicPlans();
  }

  Future<void> _loadDynamicPlans() async {
    // REAL-WORLD OPTIMIZATION:
    // When a user is already an active Premium member, their plans are not displayed
    // (they see the VIP Member Pass). Skip the network fetch upfront to eliminate
    // latency, reduce Firestore reads, and make the screen open instantaneously.
    // Plans will be lazily loaded only if the user explicitly taps "Extend Membership".
    final user = context.read<AuthBloc>().state.user;
    if (user?.hasActivePremium == true && !_showExtendPlans) {
      return;
    }
    if (!di.sl.isRegistered<SubscriptionPlansService>()) return;

    try {
      final plans = await di.sl<SubscriptionPlansService>().fetchPlans();
      if (mounted && plans.isNotEmpty) {
        _activePlansVal = plans;
        if (_selectedPlanIndexVal >= _activePlansVal.length) {
          _selectedPlanIndexVal = 0;
        }
        _updateState();
      }
    } catch (e) {
      _logger?.warning(
        'Failed to load dynamic plans, falling back to local defaults.',
      );
    }
  }

  void _startPaymentTimeout() {
    _paymentTimeout?.cancel();
    // Timeout after 2 minutes if no response
    _paymentTimeout = Timer(const Duration(minutes: 2), () {
      if (mounted && _isProcessingVal) {
        _handlePaymentTimeout();
      }
    });
  }

  void _cancelPaymentTimeout() {
    _paymentTimeout?.cancel();
    _paymentTimeout = null;
  }

  void _handlePaymentTimeout() {
    _haptic?.error();
    if (mounted) {
      _isProcessingVal = false;
      _paymentCompletedVal = true;
      _paymentSuccessVal = false;
      _isVerifyingNoticeVal = false;
      _errorMessageVal = context.tr(
        'premium.error_timeout',
        fallback: 'Payment request timed out. Please try again.',
      );
      _updateState();
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    _cancelPaymentTimeout();
    final paymentService = _paymentService;
    if (!mounted || paymentService == null || _isCancelledVal) return;

    final user = context.read<AuthBloc>().state.user;
    if (user == null) {
      if (mounted) {
        _isProcessingVal = false;
        _paymentCompletedVal = true;
        _paymentSuccessVal = false;
        _isVerifyingNoticeVal = false;
        _errorMessageVal = context.tr(
          'premium.error_session_expired',
          fallback: 'Session expired. Please restart the app.',
        );
        _updateState();
      }
      return;
    }

    void triggerCelebration() {
      if (!mounted || _isCancelledVal) return;
      context.read<AuthBloc>().add(const AuthReloadUser());
      _haptic?.success();
      if (!VowlMotion.shouldReduceMotion(context)) {
        _confettiController.play();
      }

      _showExtendPlans = false;
      _isProcessingVal = false;
      _paymentCompletedVal = true;
      _paymentSuccessVal = true;
      _isVerifyingNoticeVal = false;
      _transactionIdVal = response.paymentId;
      _errorMessageVal = null;
      _updateState();
    }

    try {
      final safeIndex = _selectedPlanIndexVal.clamp(
        0,
        _activePlansVal.length - 1,
      );
      final selectedPlan = _activePlansVal[safeIndex];
      await paymentService.upgradeToPremium(
        orderId: response.orderId ?? '',
        paymentId: response.paymentId ?? '',
        signature: response.signature ?? '',
        days: selectedPlan.days,
      );

      if (mounted) {
        triggerCelebration();
      }
    } catch (e, stackTrace) {
      _logger?.error(
        'Initial upgrade call encountered error, starting resilient verification',
        error: e,
        stackTrace: stackTrace,
      );

      // PRODUCTION RESILIENCE:
      // The gateway already confirmed payment success. An exception at this stage
      // often means Firestore updated the user doc, but the function returned 500
      // during response serialization (e.g., scoping bug), or mobile network dropped.
      // NEVER show "Payment failed - retry card" without checking Firestore state first!
      if (mounted) {
        context.read<AuthBloc>().add(const AuthReloadUser());
      }
      await Future.delayed(const Duration(milliseconds: 1200));
      if (!mounted) return;

      if (context.read<AuthBloc>().state.user?.hasActivePremium == true) {
        _logger?.debug(
          'User already has active premium status in Firestore. Displaying success overlay.',
        );
        triggerCelebration();
        return;
      }

      // Retry verification once with backoff (backend endpoint is idempotent)
      try {
        final safeIndex = _selectedPlanIndexVal.clamp(
          0,
          _activePlansVal.length - 1,
        );
        final selectedPlan = _activePlansVal[safeIndex];
        await paymentService.upgradeToPremium(
          orderId: response.orderId ?? '',
          paymentId: response.paymentId ?? '',
          signature: response.signature ?? '',
          days: selectedPlan.days,
        );
        if (mounted) {
          triggerCelebration();
          return;
        }
      } catch (retryError) {
        _logger?.error(
          'Payment upgrade retry also failed',
          error: retryError,
        );
      }

      // Final state check
      if (mounted) {
        context.read<AuthBloc>().add(const AuthReloadUser());
      }
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;

      if (context.read<AuthBloc>().state.user?.hasActivePremium == true) {
        triggerCelebration();
        return;
      }

      // Reassuring pending status notice — money was debited, never prompt user to retry card!
      _haptic?.error();
      _isProcessingVal = false;
      _paymentCompletedVal = true;
      _paymentSuccessVal = false;
      _isVerifyingNoticeVal = true;
      _transactionIdVal = response.paymentId;
      _errorMessageVal = context.tr(
        'premium.payment_verifying_notice',
        args: [response.paymentId ?? 'N/A'],
        fallback:
            'Payment received (Ref: ${response.paymentId}). Your transaction was confirmed by your bank, but server synchronization is delayed. Your Pro access will activate shortly. Please do not pay again.',
      );
      _updateState();
    }
  }

  void _handlePaymentFailure(PaymentFailureResponse response) {
    _cancelPaymentTimeout();
    final paymentService = _paymentService;
    if (!mounted || paymentService == null || _isCancelledVal) return;

    if (response.code == Razorpay.PAYMENT_CANCELLED) {
      // User cancelled checkout / swiped back -- not a failure!
      _haptic?.light();
      _isProcessingVal = false;
      _paymentCompletedVal = false;
      _paymentSuccessVal = null;
      _isVerifyingNoticeVal = false;
      _errorMessageVal = null;
      _updateState();
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'premium.payment_cancelled',
          fallback: 'Payment cancelled.',
        ),
        type: CustomSnackBarType.info,
      );
      return;
    }

    _haptic?.error();
    _isProcessingVal = false;
    _paymentCompletedVal = true;
    _paymentSuccessVal = false;
    _isVerifyingNoticeVal = false;
    // Razorpay's `response.message` is already a user-safe,
    // gateway-provided description (not a raw exception), so it is
    // fine to surface directly, with a localized fallback.
    _errorMessageVal =
        response.message ??
        context.tr(
          'premium.error_generic',
          fallback: 'Payment failed. Please try again.',
        );
    _updateState();
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    _cancelPaymentTimeout();
    if (mounted && !_isCancelledVal) {
      _isProcessingVal = false;
      _paymentCompletedVal = true;
      _paymentSuccessVal = false;
      _isVerifyingNoticeVal = true;
      _errorMessageVal = context.tr(
        'premium.external_wallet_info',
        fallback:
            'External wallet selected. If payment was completed, your premium will activate shortly.',
      );
      _updateState();
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _cancelPaymentTimeout();
    final iap = InAppPurchaseService.instance;
    iap.onPurchaseSuccess = null;
    iap.onPurchaseError = null;
    iap.onPurchaseRestored = null;
    iap.onPurchaseCanceled = null;
    // NOTE: Do NOT call _paymentService.dispose() here.
    // PaymentService is a DI singleton -- disposing it here would destroy
    // the Razorpay instance for ALL other screens. Each widget's init()
    // already re-creates the Razorpay instance safely.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final backgroundColor = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.white);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: backgroundColor,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: PopScope(
        canPop: !_isProcessingVal && !_paymentCompletedVal,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (_isProcessingVal) {
            _cancelPaymentTimeout();
            _isCancelledVal = true;
            _isProcessingVal = false;
            _updateState();
            return;
          }
          if (_paymentCompletedVal) {
            if (_paymentSuccessVal == true) {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            } else {
              _paymentCompletedVal = false;
              _paymentSuccessVal = null;
              _isVerifyingNoticeVal = false;
              _errorMessageVal = null;
              _transactionIdVal = null;
              _updateState();
            }
            return;
          }
        },
        child: Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(color: backgroundColor),
            child: Stack(
              children: [
                // 2026 Ultra-Premium Mesh Gradient Background
                Positioned(
                  top: -150.h,
                  right: -100.w,
                  child: StaticGlow(
                    color: isDark
                        ? AppColors.indigo500.withValues(alpha: 0.15)
                        : AppColors.indigo500.withValues(alpha: 0.08),
                    radius: 300,
                  ),
                ),
                Positioned(
                  bottom: -100.h,
                  left: -100.w,
                  child: StaticGlow(
                    color: isDark
                        ? AppColors.violet500.withValues(alpha: 0.15)
                        : AppColors.violet500.withValues(alpha: 0.08),
                    radius: 250,
                  ),
                ),
                Positioned(
                  top: 200.h,
                  left: -50.w,
                  child: StaticGlow(
                    color: isDark
                        ? IllustrationColors.richPurple.withValues(alpha: 0.1)
                        : IllustrationColors.richPurple.withValues(alpha: 0.05),
                    radius: 200,
                  ),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    return CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        SliverAppBar(
                          backgroundColor: backgroundColor,
                          surfaceTintColor: Colors.transparent,
                          scrolledUnderElevation: 0,
                          elevation: 0,
                          pinned: true,
                          centerTitle: false,
                          leading: IconButton(
                            icon: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            onPressed: () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go('/home');
                              }
                            },
                          ),
                          actions: [
                            Padding(
                              padding: EdgeInsetsDirectional.only(end: 16.w),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12.w,
                                  vertical: 6.h,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(
                                        0xFF6366F1,
                                      ).withValues(alpha: 0.2),
                                      const Color(
                                        0xFF8B5CF6,
                                      ).withValues(alpha: 0.1),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20.r),
                                  border: Border.all(
                                    color: const Color(
                                      0xFF6366F1,
                                    ).withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.workspace_premium_rounded,
                                      color: AppColors.indigo500,
                                      size: 14.r,
                                    ),
                                    SizedBox(width: 4.w),
                                    Text(
                                      context.tr(
                                        'premium.verified_pro_badge',
                                        fallback: 'VERIFIED PRO',
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        color: isDark
                                            ? Colors.white
                                            : Colors.black,
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _buildScrollableBody(),
                        ),
                      ],
                    );
                  },
                ),
                if (_isProcessingVal) _buildProcessingOverlay(),
                if (_paymentCompletedVal) _buildCompletedOverlay(),
                Align(
                  alignment: Alignment.topCenter,
                  child: ConfettiWidget(
                    confettiController: _confettiController,
                    blastDirectionality: BlastDirectionality.explosive,
                    emissionFrequency: 0.05,
                    numberOfParticles: 50,
                    gravity: 0.1,
                    colors: [
                      AppColors.emerald500,
                      AppColors.emerald400,
                      AppColors.amber500,
                      AppColors.indigo500,
                      AppColors.violet500,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// RESPONSIVENESS / OVERFLOW FIX
  ///
  /// The original layout was a non-scrolling `Column` that relied on
  /// `Spacer()` widgets to distribute the gap between the hero, plan list,
  /// feature bar and CTA button. That works only as long as the sum of the
  /// *fixed-size* children (hero text, 3 plan cards, feature bar, CTA
  /// button, secure-transaction label) is shorter than the available
  /// screen height. On a small phone (e.g. 320×568), at larger
  /// accessibility text-scale factors (1.3x–3x), or once strings are
  /// translated into a longer language (German, Indian regional scripts
  /// routinely run 30-50% longer than English), that sum can exceed the
  /// screen height — and a `Column` containing `Expanded`/`Spacer`
  /// children cannot be made scrollable without changes, because flexible
  /// children require *bounded* height, which a scroll view's main axis
  /// does not provide. The previous structure would either throw a
  /// "RenderFlex overflowed" error banner or assert on unbounded height,
  /// depending on exactly how it was wrapped.
  ///
  /// Fix: the layout now scrolls when content doesn't fit, and is
  /// perfectly centered (matching the original "stretch to fill" look)
  /// when it does — the standard `LayoutBuilder` +
  /// `ConstrainedBox(minHeight: ...)` + `Column(mainAxisSize: min,
  /// mainAxisAlignment: center)` idiom. The `Spacer()`s are replaced with
  /// fixed, screen-aware gaps (kept at roughly the same 1:1:1:2 ratio the
  /// original four `Spacer`/`Spacer(flex: 2)` had), since flexible gaps
  /// cannot be used inside a scrollable's unbounded main axis.
  Widget _buildAlreadyPremiumCard(bool isDark, user) {
    final DateTime? expiryDate = user?.premiumExpiryDate;
    final int daysLeft = expiryDate != null
        ? ((expiryDate.difference(DateTime.now()).inHours) / 24).ceil()
        : 0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28.r),
        gradient: isDark
            ? LinearGradient(
                colors: context.isMidnight
                    ? const [
                        AppColors.midnightSurface,
                        Color(0xFF0F172A),
                        Colors.black,
                      ]
                    : const [
                        Color(0xFF0F172A),
                        Color(0xFF1E1B4B),
                        Color(0xFF0A0F1D),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Colors.white, Color(0xFFF8FAFC), Color(0xFFEEF2FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        border: Border.all(
          color: AppColors.indigo500.withValues(alpha: isDark ? 0.35 : 0.25),
          width: 1.2,
        ),
      ),
      padding: EdgeInsets.all(AppSpacing.cardSpacious),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Top Row: Brand & Active Pulsing Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.all(5.r),
                    decoration: BoxDecoration(
                      color: AppColors.emerald500.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.checkCircle,
                      color: isDark
                          ? AppColors.emerald400
                          : AppColors.emerald600,
                      size: 16.r,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    'VOWL PRO',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: isDark ? Colors.white70 : AppColors.slate700,
                    ),
                  ),
                ],
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.emerald500.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: AppColors.emerald500.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6.r,
                      height: 6.r,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.emerald400,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.emerald400,
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      context.tr('premium.status_active', fallback: 'ACTIVE'),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        color: isDark
                            ? AppColors.emerald400
                            : const Color(0xFF047857),
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 22.h),

          // Centered Star Shield Hero
          Container(
            width: 58.r,
            height: 58.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppColors.indigo500, AppColors.violet500],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.indigo500.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.6),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Icon(
                LucideIcons.shieldCheck,
                color: Colors.white,
                size: 28.r,
              ),
            ),
          ),

          SizedBox(height: 14.h),

          // Centered Title & User Display Name
          Text(
            context.tr(
              'premium.already_premium',
              fallback: 'Pro Membership Active',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : AppColors.slate900,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            user?.displayName ??
                user?.email ??
                context.tr('premium.pro_member', fallback: 'Pro Member'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 14.sp,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white70 : AppColors.slate600,
            ),
          ),

          SizedBox(height: 20.h),

          // Expiry & Countdown Banner
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.card,
              vertical: 12.h,
            ),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : AppColors.indigo500.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : AppColors.indigo500.withValues(alpha: 0.15),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  LucideIcons.sparkles,
                  color: isDark ? AppColors.goldLight : AppColors.goldSolid,
                  size: 18.sp,
                ),
                SizedBox(width: 10.w),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        expiryDate != null && daysLeft > 1
                            ? context.tr(
                                'premium.days_remaining',
                                fallback: '$daysLeft Days Remaining',
                                args: ['$daysLeft'],
                              )
                            : (expiryDate != null && daysLeft == 1
                                  ? context.tr(
                                      'premium.one_day_remaining',
                                      fallback: '1 Day Remaining',
                                    )
                                  : (expiryDate != null &&
                                            expiryDate.isAfter(DateTime.now())
                                        ? context.tr(
                                            'premium.expiring_today',
                                            fallback: 'Expiring Today',
                                          )
                                        : context.tr(
                                            'premium.already_premium',
                                            fallback: 'Pro Membership Active',
                                          ))),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : AppColors.slate900,
                        ),
                      ),
                      if (expiryDate != null) ...[
                        SizedBox(height: 2.h),
                        Text(
                          '${context.tr('premium.valid_until', fallback: 'Valid until:')} ${DateFormat.yMMMd().format(expiryDate.toLocal())}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? Colors.white60
                                : AppColors.slate600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 20.h),

          // Primary CTA: Continue Learning
          Semantics(
            button: true,
            label: context.tr(
              'premium.continue_learning',
              fallback: context.tr(
                'premium.start_questing',
                fallback: 'Continue Learning',
              ),
            ),
            child: ScaleButton(
              onTap: () {
                _haptic?.selection();
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/home');
                }
              },
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 16.h),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.indigo500, AppColors.violet500],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.compass, color: Colors.white, size: 18.sp),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Text(
                          context.tr(
                            'premium.continue_learning',
                            fallback: context.tr(
                              'premium.start_questing',
                              fallback: 'Continue Learning',
                            ),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            color: Colors.white,
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          SizedBox(height: 10.h),

          // Secondary CTA: Extend Membership
          Semantics(
            button: true,
            label: _showExtendPlans
                ? context.tr('premium.hide_plans', fallback: 'Hide Plans')
                : context.tr(
                    'premium.extend_membership',
                    fallback: 'Extend Membership',
                  ),
            child: ScaleButton(
              onTap: () {
                _haptic?.selection();
                setState(() {
                  _showExtendPlans = !_showExtendPlans;
                });
                if (_showExtendPlans) {
                  _loadDynamicPlans();
                }
              },
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 14.h),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : AppColors.slate100,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.12)
                        : AppColors.slate300,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.calendarPlus,
                      color: isDark ? Colors.white70 : AppColors.slate700,
                      size: 16.sp,
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      _showExtendPlans
                          ? context.tr(
                              'premium.hide_plans',
                              fallback: 'Hide Plans',
                            )
                          : context.tr(
                              'premium.extend_membership',
                              fallback: 'Extend Membership',
                            ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.8)
                            : AppColors.slate800,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Icon(
                      _showExtendPlans
                          ? LucideIcons.chevronUp
                          : LucideIcons.chevronDown,
                      color: isDark ? Colors.white70 : AppColors.slate600,
                      size: 16.sp,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScrollableBody() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = context.watch<AuthBloc>().state.user;
    final isPremium = user?.hasActivePremium ?? false;
    final expiredDate = user?.premiumExpiryDate;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (!isPremium) ...[
            if (expiredDate != null) ...[
              SizedBox(height: 12.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: AppColors.rose500.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: AppColors.rose500.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.alertCircle,
                      color: isDark
                          ? const Color(0xFFFB7185)
                          : const Color(0xFFBE123C),
                      size: 16.sp,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        context.tr(
                          'premium.membership_expired_notice',
                          fallback:
                              'Your Pro Membership expired on ${DateFormat.yMMMd().format(expiredDate.toLocal())}. Renew below to restore VIP benefits!',
                          args: [
                            DateFormat.yMMMd().format(expiredDate.toLocal()),
                          ],
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          color: isDark ? Colors.white : AppColors.slate900,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 16.h),
            const PremiumHero(),
            SizedBox(height: 20.h),
            const ModernFeatureBar(),
            SizedBox(height: 24.h),
            _buildPlanList(),
            SizedBox(height: 24.h),
            _buildPaymentMethodSelector(isDark),
            _buildCTAButton(),
          ] else ...[
            SizedBox(height: 16.h),
            _buildAlreadyPremiumCard(isDark, user),
            if (_showExtendPlans) ...[
              SizedBox(height: 20.h),
              const ModernFeatureBar(),
              SizedBox(height: 24.h),
              _buildPlanList(),
              SizedBox(height: 24.h),
              _buildPaymentMethodSelector(isDark),
              _buildCTAButton(),
            ],
          ],
          SizedBox(height: 20.h),
          _buildSecureTag(),
          SizedBox(height: 8.h),
          _buildTermsAndPolicy(),
          SizedBox(height: 24.h + MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }

  Widget _buildProcessingOverlay() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? const Color(0xFF131A29) : Colors.white);

    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: isDark ? 0.78 : 0.65),
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(24.w),
            child: Container(
              width: double.infinity,
              constraints: BoxConstraints(maxWidth: 340.w),
              padding: EdgeInsets.all(24.r),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(
                  color: AppColors.indigo500.withValues(
                    alpha: isDark ? 0.35 : 0.22,
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 48.r,
                    height: 48.r,
                    child: VowlButtonSpinner(
                      color: isDark ? AppColors.indigo400 : AppColors.indigo600,
                      size: 36.r,
                    ),
                  ),
                  SizedBox(height: 18.h),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      context.tr(
                        'premium.processing_title',
                        fallback: 'Processing Payment...',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        color: isDark ? Colors.white : AppColors.slate900,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    context.tr(
                      'premium.processing_subtitle',
                      fallback: 'Setting up your payment session. Please wait...',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      color: isDark ? AppColors.slate300 : AppColors.slate600,
                      fontSize: 12.5.sp,
                    ),
                  ),
                  SizedBox(height: 18.h),
                  TextButton(
                    onPressed: () {
                      _cancelPaymentTimeout();
                      _isCancelledVal = true;
                      _isProcessingVal = false;
                      _updateState();
                    },
                    child: Text(
                      context.tr('common.cancel', fallback: 'CANCEL'),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        color: isDark ? AppColors.slate300 : AppColors.slate600,
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompletedOverlay() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: isDark ? 0.75 : 0.55),
        child: Center(
          child: _paymentSuccessVal == true
              ? PremiumSuccessOverlay(
                  transactionId: _transactionIdVal,
                  onBeginAdventure: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/home');
                    }
                  },
                )
              : PremiumFailureOverlay(
                  errorMessage: _errorMessageVal,
                  isPendingVerification: _isVerifyingNoticeVal,
                  transactionId: _transactionIdVal,
                  onRetry: () {
                    context.read<AuthBloc>().add(const AuthReloadUser());
                    final user = context.read<AuthBloc>().state.user;
                    if (user?.hasActivePremium == true) {
                      _paymentSuccessVal = true;
                      _isVerifyingNoticeVal = false;
                      _errorMessageVal = null;
                      _updateState();
                      return;
                    }
                    _paymentCompletedVal = false;
                    _paymentSuccessVal = null;
                    _isVerifyingNoticeVal = false;
                    _errorMessageVal = null;
                    _transactionIdVal = null;
                    _updateState();
                  },
                  onClose: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/home');
                    }
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildPlanList() {
    return Column(
      children: List.generate(_activePlansVal.length, (index) {
        final plan = _activePlansVal[index];

        // When Google Play is selected, find the matching product price
        String? googlePlayPrice;
        if (_selectedPaymentMethod == PaymentMethod.googlePlay) {
          final productId = InAppPurchaseService.getPremiumProductId(
            planId: plan.id,
            planName: plan.name,
            days: plan.days,
            index: index,
          );
          final iap = InAppPurchaseService.instance;
          final match = iap.products.where((p) => p.id == productId);
          if (match.isNotEmpty) {
            googlePlayPrice = match.first.price;
          }
        }

        return PremiumPlanCard(
          plan: plan,
          isSelected: _selectedPlanIndexVal == index,
          googlePlayPrice: googlePlayPrice,
          onTap: () {
            _haptic?.selection();
            _selectedPlanIndexVal = index;
            _updateState();
          },
        );
      }),
    );
  }

  Widget _buildPaymentMethodSelector(bool isDark) {
    if (!InAppPurchaseService.isUserInIndia) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: 24.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            child: Text(
              context
                  .tr(
                    'premium.select_payment_method',
                    fallback: 'PAYMENT METHOD',
                  )
                  .toUpperCase(),
              style: TextStyle(
                fontFamily: 'Outfit',
                color: isDark ? Colors.white70 : AppColors.slate600,
                fontSize: 11.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ),
          SizedBox(height: 12.h),
          Container(
            decoration: BoxDecoration(
              color: context.isMidnight
                  ? AppColors.midnightSurface
                  : (isDark ? AppColors.midnightNavy : Colors.white),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : AppColors.slate200,
                width: 1,
              ),
            ),
            child: Column(
              children: [
                _buildPaymentTile(
                  isDark: isDark,
                  method: PaymentMethod.razorpay,
                  title: context.tr(
                    'premium.payment_razorpay',
                    fallback: 'UPI / Credit Card',
                  ),
                  subtitle: context.tr(
                    'premium.payment_razorpay_subtitle',
                    fallback: 'Zero extra platform fees',
                  ),
                  icon: Icons.account_balance_wallet_rounded,
                  iconColor: AppColors.violet500,
                  isFirst: true,
                  isLast: false,
                ),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : AppColors.slate100,
                  indent: 56.w,
                ),
                _buildPaymentTile(
                  isDark: isDark,
                  method: PaymentMethod.googlePlay,
                  title: context.tr(
                    Platform.isIOS
                        ? 'premium.payment_app_store'
                        : 'premium.payment_google_play',
                    fallback: Platform.isIOS
                        ? 'App Store'
                        : 'Google Play Billing',
                  ),
                  subtitle: context.tr(
                    'premium.payment_google_play_subtitle',
                    fallback: 'Includes local taxes & fees',
                  ),
                  icon: Platform.isIOS
                      ? Icons.apple_rounded
                      : Icons.play_arrow_rounded,
                  iconColor: isDark
                      ? AppColors.emerald400
                      : AppColors.emerald600,
                  isFirst: false,
                  isLast: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentTile({
    required bool isDark,
    required PaymentMethod method,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool isFirst,
    required bool isLast,
  }) {
    final isSelected = _selectedPaymentMethod == method;
    return GestureDetector(
      onTap: () {
        if (!isSelected) {
          _haptic?.selection();
          setState(() {
            _selectedPaymentMethod = method;
          });
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          vertical: 16.h,
          horizontal: AppSpacing.card,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.indigo500.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.vertical(
            top: isFirst ? Radius.circular(20.r) : Radius.zero,
            bottom: isLast ? Radius.circular(20.r) : Radius.zero,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 20.sp),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      color: isDark ? Colors.white : AppColors.slate900,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      color: isDark ? Colors.white60 : AppColors.slate600,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Container(
                padding: EdgeInsets.all(4.r),
                decoration: const BoxDecoration(
                  color: AppColors.indigo500,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 14.sp,
                ),
              )
            else
              Container(
                width: 22.r,
                height: 22.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? Colors.white30 : AppColors.slate300,
                    width: 2,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCTAButton() {
    final safeIndex = _selectedPlanIndexVal.clamp(0, _activePlansVal.length - 1);
    final selectedPlan = _activePlansVal[safeIndex];

    String priceFormatted;
    if (_selectedPaymentMethod == PaymentMethod.googlePlay) {
      // Use the ACTUAL Google Play price (localized, with correct currency)
      // instead of guessing with a hardcoded 30% markup.
      final productId = InAppPurchaseService.getPremiumProductId(
        planId: selectedPlan.id,
        planName: selectedPlan.name,
        days: selectedPlan.days,
        index: safeIndex,
      );
      final iap = InAppPurchaseService.instance;
      final matchingProducts = iap.products.where((p) => p.id == productId);
      if (matchingProducts.isNotEmpty) {
        priceFormatted = matchingProducts.first.price;
      } else {
        // Products not loaded yet — show Razorpay price as fallback
        priceFormatted = NumberFormat.simpleCurrency(
          locale: Localizations.localeOf(context).toString(),
          name: selectedPlan.currency,
          decimalDigits: 0,
        ).format(selectedPlan.price);
      }
    } else {
      priceFormatted = NumberFormat.simpleCurrency(
        locale: Localizations.localeOf(context).toString(),
        name: selectedPlan.currency,
        decimalDigits: 0,
      ).format(selectedPlan.price);
    }

    final leftText = _isProcessingVal
        ? context.tr('premium.cta_processing', fallback: 'PROCESSING...')
        : context.tr('premium.cta_continue', fallback: 'Continue');

    return Semantics(
      button: true,
      enabled: !_isProcessingVal,
      label: leftText,
      child: ScaleButton(
        onTap: _isProcessingVal ? null : _onActivatePressed,
        child: Container(
          width: double.infinity,
          height: 60.h,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.indigo500, AppColors.violet500],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1.2,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_isProcessingVal)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const VowlButtonSpinner(color: Colors.white),
                      SizedBox(width: 12.w),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            leftText,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              color: Colors.white,
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        leftText,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          color: Colors.white,
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                if (!_isProcessingVal) ...[
                  SizedBox(width: 12.w),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          priceFormatted,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onActivatePressed() async {
    _haptic?.heavy();
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;

    _isCancelledVal = false;
    _isVerifyingNoticeVal = false;
    _isProcessingVal = true;
    _updateState();

    final safeIndex = _selectedPlanIndexVal.clamp(0, _activePlansVal.length - 1);
    final plan = _activePlansVal[safeIndex];

    try {
      final internetConnection = di.sl.isRegistered<InternetConnection>()
          ? di.sl<InternetConnection>()
          : InternetConnection();
      final hasConnection = await internetConnection.hasInternetAccess;
      if (!hasConnection) {
        if (!mounted || _isCancelledVal) return;
        _haptic?.error();
        _isProcessingVal = false;
        _paymentCompletedVal = true;
        _paymentSuccessVal = false;
        _isVerifyingNoticeVal = false;
        _errorMessageVal = context.tr(
          'premium.no_network',
          fallback:
              'No internet connection. Please check your network and try again.',
        );
        _updateState();
        return;
      }
      if (!mounted || _isCancelledVal) return;

      if (_selectedPaymentMethod == PaymentMethod.googlePlay) {
        final productId = InAppPurchaseService.getPremiumProductId(
          planId: plan.id,
          planName: plan.name,
          days: plan.days,
          index: safeIndex,
        );

        final iap = InAppPurchaseService.instance;
        try {
          final matchingProducts = iap.products
              .where((p) => p.id == productId)
              .toList();
          if (matchingProducts.isEmpty) {
            if (!mounted) return;
            // Reset processing and show error
            _isProcessingVal = false;
            _paymentCompletedVal = true;
            _paymentSuccessVal = false;
            _errorMessageVal = context.tr(
              'premium.error_product_unavailable',
              fallback: 'Product not available. Please try again later.',
            );
            _updateState();
            return;
          }
          final product = matchingProducts.first;
          iap.onPurchaseSuccess = (purchase) async {
            _cancelPaymentTimeout();
            if (!mounted) return;
            try {
              final user = context.read<AuthBloc>().state.user;
              if (user != null) {
                // The InAppPurchaseService._verifyAndDeliver() has already
                // called the validateIAPReceipt Cloud Function which validates
                // the receipt AND grants premium on the server. Now refresh
                // the local user state to reflect the new premium status.
                if (mounted && !_isCancelledVal) {
                  context.read<AuthBloc>().add(const AuthReloadUser());
                  _haptic?.success();
                  if (!VowlMotion.shouldReduceMotion(context)) {
                    _confettiController.play();
                  }
                  _isProcessingVal = false;
                  _paymentCompletedVal = true;
                  _paymentSuccessVal = true;
                  _isVerifyingNoticeVal = false;
                  _transactionIdVal = purchase.purchaseID;
                  _errorMessageVal = null;
                  _updateState();
                }
              } else {
                _isProcessingVal = false;
                _paymentCompletedVal = true;
                _paymentSuccessVal = false;
                _errorMessageVal = context.tr(
                  'premium.error_session_expired',
                  fallback: 'Session expired. Please restart the app.',
                );
                _updateState();
              }
            } catch (e, stackTrace) {
              _logger?.error(
                'IAP upgrade failed after purchase',
                error: e,
                stackTrace: stackTrace,
              );
              if (mounted) {
                _haptic?.error();
                _isProcessingVal = false;
                _paymentCompletedVal = true;
                _paymentSuccessVal = false;
                _errorMessageVal = context.tr(
                  'premium.error_upgrade_failed',
                  fallback:
                      'We couldn\'t activate your Pro access. Please contact support with your transaction ID.',
                );
                _updateState();
              }
            }
          };
          iap.onPurchaseError = (error) {
            _cancelPaymentTimeout();
            if (!mounted) return;
            _haptic?.error();
            _isProcessingVal = false;
            _paymentCompletedVal = true;
            _paymentSuccessVal = false;
            _errorMessageVal = error;
            _updateState();
          };
          iap.onPurchaseCanceled = (message) {
            if (!mounted) return;
            _cancelPaymentTimeout();
            _isProcessingVal = false;
            // Just reset to plan selection, no error overlay
            _updateState();
            _haptic?.light();
          };
          await iap.buyProduct(product);
          _startPaymentTimeout();
        } catch (e) {
          if (!mounted) return;
          _isProcessingVal = false;
          _paymentCompletedVal = true;
          _paymentSuccessVal = false;
          _errorMessageVal = context.tr(
            'premium.error_product_not_found',
            fallback: 'Product not found',
          );
          _updateState();
        }
      } else {
        final prefs = di.sl.isRegistered<SharedPreferences>()
            ? di.sl<SharedPreferences>()
            : await SharedPreferences.getInstance();
        String contact = prefs.getString('user_payment_contact') ?? '';
        if (contact.isEmpty) {
          try {
            contact = FirebaseAuth.instance.currentUser?.phoneNumber ?? '';
          } catch (_) {
            // Firebase not initialized in tests or no user phone available
          }
        }

        if (contact.isEmpty && mounted) {
          _isProcessingVal = false;
          _updateState();

          final enteredPhone = await _showContactBottomSheet(context);
          if (enteredPhone == null) {
            // User cancelled out of the phone prompt
            return;
          }
          contact = enteredPhone;
          if (contact.isNotEmpty) {
            await prefs.setString('user_payment_contact', contact);
          }

          if (!mounted || _isCancelledVal) return;
          _isProcessingVal = true;
          _updateState();
        }

        if (!mounted || _isCancelledVal) return;
        final paymentService = _paymentService;
        final checkoutOpened = paymentService != null
            ? await paymentService.purchaseSubscription(
                contact: contact,
                email: user.email,
                planId: plan.id,
                days: plan.days,
                planName: plan.name,
                currency: plan.currency,
              )
            : false;

        if (!mounted || _isCancelledVal) return;
        if (checkoutOpened) {
          _startPaymentTimeout();
        } else {
          // Checkout failed to open (missing key, uninitialized SDK, etc.)
          if (!mounted) return;
          _haptic?.error();
          _isProcessingVal = false;
          _paymentCompletedVal = true;
          _paymentSuccessVal = false;
          _errorMessageVal = context.tr(
            'premium.error_checkout_failed',
            fallback: 'Could not open payment. Please try again later.',
          );
          _updateState();
        }
      }
    } catch (e) {
      // Order creation failed (network, server error, etc.)
      if (!mounted) return;
      _haptic?.error();
      _isProcessingVal = false;
      _paymentCompletedVal = true;
      _paymentSuccessVal = false;
      _errorMessageVal = context.tr(
        'premium.error_order_failed',
        fallback:
            'Unable to create payment order. Please check your connection and try again.',
      );
      _updateState();
    }
  }

  Future<String?> _showContactBottomSheet(BuildContext context) {
    return ContactPhoneBottomSheet.show(context);
  }

  Future<void> _launchLegalUrl(String urlString) async {
    _haptic?.selection();
    final url = Uri.parse(urlString);
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      _logger?.warning('Could not launch legal url $urlString: $e');
    }
  }

  Widget _buildSecureTag() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      context.tr(
        'premium.secure_transaction_tag',
        fallback: '100% SECURE CHECKOUT • NO AUTO-RENEWAL',
      ),
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Outfit',
        color: isDark ? Colors.white60 : AppColors.slate600,
        fontSize: 9.sp,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildTermsAndPolicy() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? Colors.white60 : AppColors.slate600;

    return Column(
      children: [
        Text(
          context.tr(
            'premium.cancellation_note',
            fallback:
                'One-time payment. Access for the selected duration. No recurring charges.',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Outfit',
            color: muted,
            fontSize: 11.sp,
            height: 1.4,
          ),
        ),
        SizedBox(height: 6.h),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(4.r),
              onTap: () => _launchLegalUrl(
                AppUrls.termsOfService,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
                child: Text(
                  context.tr('premium.terms', fallback: 'Terms'),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    color: muted,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                    decorationColor: muted,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w),
              child: Text(
                '•',
                style: TextStyle(color: muted, fontSize: 10.sp),
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(4.r),
              onTap: () => _launchLegalUrl(
                AppUrls.privacyPolicy,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
                child: Text(
                  context.tr('premium.privacy', fallback: 'Privacy'),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    color: muted,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                    decorationColor: muted,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w),
              child: Text(
                '•',
                style: TextStyle(color: muted, fontSize: 10.sp),
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(4.r),
              onTap: () => _launchLegalUrl(
                AppUrls.refundPolicy,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
                child: Text(
                  context.tr(
                    'premium.refund_policy',
                    fallback: 'Refund Policy',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    color: muted,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                    decorationColor: muted,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
