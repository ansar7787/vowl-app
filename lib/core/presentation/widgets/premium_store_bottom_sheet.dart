import 'dart:async';
import 'dart:io';

import 'package:confetti/confetti.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/presentation/widgets/contact_phone_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/services/in_app_purchase_service.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/coin_packs_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/payment_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Bottom sheet presenting coin & key packs with verified checkout, live
/// balance feedback, and in-sheet processing, success, and recovery states.
class PremiumStoreBottomSheet extends StatefulWidget {
  const PremiumStoreBottomSheet({super.key});

  /// Opens the [PremiumStoreBottomSheet] over the root navigator.
  static Future<void> show({required BuildContext context}) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const PremiumStoreBottomSheet(),
    );
  }

  @override
  State<PremiumStoreBottomSheet> createState() =>
      _PremiumStoreBottomSheetState();
}

class _PremiumStoreBottomSheetState extends State<PremiumStoreBottomSheet> {
  static const List<CoinPack> _fallbackPacks = [
    CoinPack(
      id: 'starter_pack',
      titleKey: 'store.starter_pack',
      titleFallback: 'Starter Pack',
      coins: 500,
      keys: 0,
      price: 9.0,
      iconName: 'monetization_on_rounded',
      colorHex: '#FFC107',
      isBestValue: false,
      displayOrder: 1,
    ),
    CoinPack(
      id: 'explorer_pack',
      titleKey: 'store.explorer_pack',
      titleFallback: 'Explorer Pack',
      coins: 1200,
      keys: 2,
      price: 19.0,
      iconName: 'explore_rounded',
      colorHex: '#6366F1',
      isBestValue: false,
      displayOrder: 2,
    ),
    CoinPack(
      id: 'master_pack',
      titleKey: 'store.master_pack',
      titleFallback: 'Master Pack',
      coins: 4000,
      keys: 8,
      price: 29.0,
      iconName: 'diamond_rounded',
      colorHex: '#EC4899',
      isBestValue: true,
      displayOrder: 3,
    ),
  ];

  late final PaymentService? _paymentService =
      di.sl.isRegistered<PaymentService>() ? di.sl<PaymentService>() : null;
  HapticService? get _haptic =>
      di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;
  AppLogger? get _logger =>
      di.sl.isRegistered<AppLogger>() ? di.sl<AppLogger>() : null;

  late final ConfettiController _confettiController;
  late bool _useGooglePlay;

  bool _isLoadingPacks = true;
  List<CoinPack> _activePacks = [];

  bool _isProcessing = false;
  bool _isCancelled = false;
  bool _paymentCompleted = false;
  bool _paymentSuccess = false;
  bool _isVerifyingNotice = false;

  CoinPack? _pendingPack;
  CoinPack? _lastAttemptedPack;
  CoinPack? _creditedPack;
  String? _errorMessage;
  String? _transactionId;
  Timer? _paymentTimeout;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    _useGooglePlay = InAppPurchaseService.shouldUseIAP;
    _paymentService?.init(
      onSuccess: _handlePaymentSuccess,
      onFailure: _handlePaymentFailure,
      onExternalWallet: _handleExternalWallet,
    );
    _loadDynamicPacks();
  }

  @override
  void dispose() {
    _cancelPaymentTimeout();
    _confettiController.dispose();
    final iap = InAppPurchaseService.instance;
    iap.onPurchaseSuccess = null;
    iap.onPurchaseError = null;
    iap.onPurchaseCanceled = null;
    // _paymentService is a shared DI singleton — never dispose it here.
    super.dispose();
  }

  AuthBloc? _tryWatchAuthBloc(BuildContext context) {
    try {
      return context.watch<AuthBloc>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  AuthBloc? _tryReadAuthBloc(BuildContext context) {
    try {
      return context.read<AuthBloc>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _loadDynamicPacks() async {
    if (!di.sl.isRegistered<CoinPacksService>()) {
      if (mounted) {
        setState(() {
          _activePacks = _fallbackPacks;
          _isLoadingPacks = false;
        });
      }
      return;
    }

    try {
      final packs = await di.sl<CoinPacksService>().fetchPacks();
      if (mounted) {
        setState(() {
          _activePacks = packs.isNotEmpty ? packs : _fallbackPacks;
          _isLoadingPacks = false;
        });
      }
    } catch (e, stackTrace) {
      _logger?.error(
        'Failed to fetch coin packs, using fallbacks',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() {
          _activePacks = _fallbackPacks;
          _isLoadingPacks = false;
        });
      }
    }
  }

  void _startPaymentTimeout() {
    _paymentTimeout?.cancel();
    _paymentTimeout = Timer(const Duration(minutes: 2), () {
      if (mounted && _isProcessing) {
        _handlePaymentTimeout();
      }
    });
  }

  void _cancelPaymentTimeout() {
    _paymentTimeout?.cancel();
    _paymentTimeout = null;
  }

  void _cancelProcessing() {
    _cancelPaymentTimeout();
    _haptic?.light();
    if (!mounted) return;
    setState(() {
      _isCancelled = true;
      _isProcessing = false;
      _pendingPack = null;
    });
  }

  void _dismissResultOverlay() {
    _haptic?.selection();
    if (!mounted) return;
    setState(() {
      _paymentCompleted = false;
      _paymentSuccess = false;
      _isVerifyingNotice = false;
      _errorMessage = null;
      _transactionId = null;
      _creditedPack = null;
    });
  }

  void _showFailureOverlay(
    String message, {
    bool isVerifyingNotice = false,
    String? transactionId,
  }) {
    _cancelPaymentTimeout();
    _haptic?.error();
    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _pendingPack = null;
      _paymentCompleted = true;
      _paymentSuccess = false;
      _isVerifyingNotice = isVerifyingNotice;
      _errorMessage = message;
      _transactionId = transactionId;
    });
  }

  void _completePurchaseSuccess(CoinPack pack, {String? transactionId}) {
    _cancelPaymentTimeout();
    if (!mounted) return;
    _haptic?.success();
    if (di.sl.isRegistered<SoundService>()) {
      di.sl<SoundService>().playCoinTally(count: 8);
    }
    _tryReadAuthBloc(context)?.add(const AuthReloadUser());
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    setState(() {
      _isProcessing = false;
      _pendingPack = null;
      _paymentCompleted = true;
      _paymentSuccess = true;
      _isVerifyingNotice = false;
      _errorMessage = null;
      _creditedPack = pack;
      _transactionId = transactionId;
    });
    if (!reduceMotion) {
      _confettiController.play();
    }
  }

  void _handlePaymentTimeout() {
    _showFailureOverlay(
      context.tr(
        'premium.error_timeout',
        fallback: 'Payment request timed out. Please try again.',
      ),
    );
  }

  // ---------------- Payment Handlers ----------------

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    _cancelPaymentTimeout();
    if (!mounted || _isCancelled) return;

    final pack = _pendingPack ?? _lastAttemptedPack;
    final paymentService = _paymentService;
    if (pack == null || paymentService == null) {
      setState(() {
        _isProcessing = false;
        _pendingPack = null;
      });
      return;
    }

    final String paymentRef = (response.paymentId?.isNotEmpty ?? false)
        ? response.paymentId!
        : (response.orderId ?? '');
    final int initialCoins = _tryReadAuthBloc(context)?.state.user?.coins ?? 0;

    // 1. Primary backend verification & grant
    try {
      await paymentService.verifyCoinPurchase(
        orderId: response.orderId ?? '',
        paymentId: response.paymentId ?? '',
        signature: response.signature ?? '',
        coins: pack.coins,
        keys: pack.keys,
        packId: pack.id,
      );
      _completePurchaseSuccess(pack, transactionId: paymentRef);
      return;
    } catch (e, stackTrace) {
      _logger?.error(
        'Initial verifyCoinPurchase failed, checking balance delta & retrying',
        error: e,
        stackTrace: stackTrace,
      );

      // 2. Check if backend webhook/cloud function already updated user coins
      if (mounted) {
        _tryReadAuthBloc(context)?.add(const AuthReloadUser());
      }
      await Future.delayed(const Duration(milliseconds: 1200));
      if (!mounted || _isCancelled) return;

      final afterFirstReloadCoins =
          _tryReadAuthBloc(context)?.state.user?.coins ?? 0;
      if (afterFirstReloadCoins > initialCoins) {
        _logger?.debug(
          'Coins updated in Firestore. Completing purchase as success.',
        );
        _completePurchaseSuccess(pack, transactionId: paymentRef);
        return;
      }

      // 3. Idempotent retry
      try {
        await paymentService.verifyCoinPurchase(
          orderId: response.orderId ?? '',
          paymentId: response.paymentId ?? '',
          signature: response.signature ?? '',
          coins: pack.coins,
          keys: pack.keys,
          packId: pack.id,
        );
        _completePurchaseSuccess(pack, transactionId: paymentRef);
        return;
      } catch (retryError, retryStack) {
        _logger?.error(
          'Retry verifyCoinPurchase failed, polling user balance once more',
          error: retryError,
          stackTrace: retryStack,
        );
      }

      // 4. Final Firestore balance check before calming pending notice
      if (mounted) {
        _tryReadAuthBloc(context)?.add(const AuthReloadUser());
      }
      await Future.delayed(const Duration(milliseconds: 1500));
      if (!mounted || _isCancelled) return;

      final finalCoins = _tryReadAuthBloc(context)?.state.user?.coins ?? 0;
      if (finalCoins > initialCoins) {
        _completePurchaseSuccess(pack, transactionId: paymentRef);
        return;
      }

      final refLabel = paymentRef.isNotEmpty ? paymentRef : 'unknown';
      _showFailureOverlay(
        context.tr(
          'store.payment_verifying_notice',
          args: [refLabel],
          fallback:
              'Payment received (Ref: $refLabel). Your transaction was confirmed by your bank, but server synchronization is delayed. Your items will be added shortly. Please do not pay again.',
        ),
        isVerifyingNotice: true,
        transactionId: paymentRef,
      );
    }
  }

  void _handlePaymentFailure(PaymentFailureResponse response) {
    _cancelPaymentTimeout();
    if (!mounted || _isCancelled) return;
    if (response.code == Razorpay.PAYMENT_CANCELLED) {
      _haptic?.light();
      setState(() {
        _isProcessing = false;
        _pendingPack = null;
        _paymentCompleted = false;
        _paymentSuccess = false;
        _isVerifyingNotice = false;
        _errorMessage = null;
      });
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'store.purchase_cancelled',
          fallback: 'Purchase cancelled.',
        ),
        type: CustomSnackBarType.info,
      );
      return;
    }

    _showFailureOverlay(
      response.message?.isNotEmpty == true
          ? response.message!
          : context.tr(
              'store.purchase_failed',
              fallback: 'Purchase failed. Please try again.',
            ),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    _cancelPaymentTimeout();
    if (!mounted || _isCancelled) return;
    _haptic?.light();
    _showFailureOverlay(
      context.tr(
        'premium.external_wallet_info',
        fallback:
            'External wallet selected. If payment was completed, your items will arrive shortly.',
      ),
      isVerifyingNotice: true,
    );
  }

  // ---------------- Purchase Flow ----------------

  Future<bool> _hasInternetAccess() async {
    try {
      final internet = di.sl.isRegistered<InternetConnection>()
          ? di.sl<InternetConnection>()
          : InternetConnection();
      return await internet.hasInternetAccess;
    } catch (_) {
      return false;
    }
  }

  Future<void> _onPackTap(CoinPack pack) async {
    if (_isProcessing || _paymentSuccess) return;

    final user = _tryReadAuthBloc(context)?.state.user;
    if (user == null) return;

    _haptic?.selection();
    setState(() {
      _isCancelled = false;
      _isProcessing = true;
      _pendingPack = pack;
      _lastAttemptedPack = pack;
      _paymentCompleted = false;
      _paymentSuccess = false;
      _isVerifyingNotice = false;
      _errorMessage = null;
      _transactionId = null;
      _creditedPack = null;
    });

    final hasInternet = await _hasInternetAccess();
    if (!mounted || _isCancelled) return;
    if (!hasInternet) {
      _showFailureOverlay(
        context.tr(
          'premium.no_network',
          fallback:
              'No internet connection. Please check your network and try again.',
        ),
      );
      return;
    }

    final packTitle = context.tr(pack.titleKey, fallback: pack.titleFallback);

    if (_useGooglePlay) {
      await _startGooglePlayPurchase(pack);
      return;
    }

    await _startRazorpayPurchase(pack, user.email, packTitle);
  }

  Future<void> _startGooglePlayPurchase(CoinPack pack) async {
    final productId = InAppPurchaseService.getCoinPackProductId(
      packId: pack.id,
      coins: pack.coins,
      index: _activePacks.indexOf(pack),
    );

    final iap = InAppPurchaseService.instance;
    ProductDetails? product;
    final matching = iap.products.where((p) => p.id == productId).toList();
    if (matching.isNotEmpty) {
      product = matching.first;
    } else {
      final coinMatches = iap.products
          .where((p) => p.id.contains('${pack.coins}'))
          .toList();
      if (coinMatches.isNotEmpty) {
        product = coinMatches.first;
      }
    }

    if (product == null) {
      _showFailureOverlay(
        context.tr(
          'store.product_not_found',
          fallback: 'Product not found. Please try again later.',
        ),
      );
      return;
    }

    try {
      iap.onPurchaseSuccess = (purchase) {
        if (!mounted || _isCancelled) return;
        _completePurchaseSuccess(
          pack,
          transactionId: purchase.purchaseID,
        );
      };
      iap.onPurchaseError = (error) {
        if (!mounted || _isCancelled) return;
        _showFailureOverlay(
          error.isNotEmpty
              ? error
              : context.tr(
                  'store.purchase_failed',
                  fallback: 'Purchase failed. Please try again.',
                ),
        );
      };
      iap.onPurchaseCanceled = (message) {
        _cancelPaymentTimeout();
        if (!mounted || _isCancelled) return;
        _haptic?.light();
        setState(() {
          _isProcessing = false;
          _pendingPack = null;
        });
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'store.purchase_cancelled',
            fallback: 'Purchase cancelled.',
          ),
          type: CustomSnackBarType.info,
        );
      };

      await iap.buyProduct(product);
      if (mounted && _isProcessing && !_isCancelled) {
        _startPaymentTimeout();
      }
    } catch (e, stackTrace) {
      _logger?.error(
        'Google Play coin pack purchase failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (!mounted || _isCancelled) return;
      _showFailureOverlay(
        context.tr(
          'premium.error_product_unavailable',
          fallback: 'Product not available. Please try again later.',
        ),
      );
    }
  }

  Future<void> _startRazorpayPurchase(
    CoinPack pack,
    String email,
    String packTitle,
  ) async {
    final paymentService = _paymentService;
    if (paymentService == null) {
      _showFailureOverlay(
        context.tr(
          'store.checkout_error',
          fallback: 'Could not open payment. Please try again.',
        ),
      );
      return;
    }

    try {
      final prefs = di.sl.isRegistered<SharedPreferences>()
          ? di.sl<SharedPreferences>()
          : await SharedPreferences.getInstance();
      String contact = prefs.getString('user_payment_contact') ?? '';
      if (contact.isEmpty) {
        try {
          contact = FirebaseAuth.instance.currentUser?.phoneNumber ?? '';
        } catch (_) {}
      }

      if (contact.isEmpty && mounted) {
        setState(() => _isProcessing = false);
        final enteredPhone = await ContactPhoneBottomSheet.show(context);
        if (!mounted) return;
        if (enteredPhone == null) {
          setState(() => _pendingPack = null);
          return;
        }
        contact = enteredPhone;
        if (contact.isNotEmpty) {
          await prefs.setString('user_payment_contact', contact);
        }
        if (!mounted || _isCancelled) return;
        setState(() => _isProcessing = true);
      }

      final orderData = await paymentService.createOrder(packId: pack.id);
      if (!mounted || _isCancelled) return;

      final orderId = orderData['orderId'] as String;
      final serverAmount = (orderData['amount'] as num).toDouble() / 100;
      final serverCurrency = orderData['currency'] as String? ?? 'INR';

      final launched = paymentService.openCheckout(
        amount: serverAmount,
        contact: contact,
        email: email,
        orderId: orderId,
        currency: serverCurrency,
        description: 'Vowl Store - $packTitle',
      );

      if (launched) {
        _startPaymentTimeout();
      } else {
        _showFailureOverlay(
          context.tr(
            'store.checkout_error',
            fallback: 'Could not open payment. Please try again.',
          ),
        );
      }
    } catch (e, stackTrace) {
      _logger?.error(
        'Error preparing coin pack order for checkout',
        error: e,
        stackTrace: stackTrace,
      );
      _showFailureOverlay(
        context.tr(
          'store.order_error',
          fallback:
              'Unable to process payment right now. Please try again later.',
        ),
      );
    }
  }

  // ---------------- Color & Formatting Helpers ----------------

  /// Returns an opaque pill background darkened just enough in HSL space so
  /// pure [Colors.white] text always satisfies WCAG AA contrast (>= 4.5:1).
  static Color _resolvePillBackground(Color accent) {
    final hsl = HSLColor.fromColor(accent);
    var current = accent;
    var lightness = hsl.lightness;
    while (_contrastWithWhite(current) < 4.5 && lightness > 0.14) {
      lightness = (lightness - 0.05).clamp(0.14, 1.0);
      current = hsl
          .withSaturation((hsl.saturation + 0.06).clamp(0.0, 1.0))
          .withLightness(lightness)
          .toColor();
    }
    return current;
  }

  static double _contrastWithWhite(Color bg) =>
      1.05 / (bg.computeLuminance() + 0.05);

  Color _resolveReadableAccent(Color accent, {required bool isDark}) {
    if (accent.computeLuminance() > 0.48) {
      return isDark ? AppColors.amber400 : AppColors.amber600;
    }
    return accent;
  }

  Color _getColorFromHex(String hexColor) {
    var clean = hexColor.toUpperCase().replaceAll('#', '');
    if (clean.length == 6) {
      clean = 'FF$clean';
    }
    return Color(int.tryParse(clean, radix: 16) ?? 0xFFF59E0B);
  }

  String _resolvePriceText(CoinPack pack, int index) {
    if (_useGooglePlay) {
      final productId = InAppPurchaseService.getCoinPackProductId(
        packId: pack.id,
        coins: pack.coins,
        index: index,
      );
      final match = InAppPurchaseService.instance.products.where(
        (p) => p.id == productId,
      );
      if (match.isNotEmpty) {
        return match.first.price;
      }
      return '...';
    }
    return '₹${pack.price.toInt()}';
  }

  Widget _buildPackIcon(String iconName, Color iconTint) {
    switch (iconName) {
      case 'monetization_on_rounded':
      case 'coins':
        return VowlCoinIcon.stack(size: 32.r, showShadow: false);
      case 'explore_rounded':
        return Icon(Icons.explore_rounded, color: iconTint, size: 28.r);
      case 'diamond_rounded':
        return Icon(Icons.diamond_rounded, color: iconTint, size: 28.r);
      case 'shopping_bag_rounded':
        return Icon(Icons.shopping_bag_rounded, color: iconTint, size: 28.r);
      case 'card_giftcard_rounded':
        return Icon(Icons.card_giftcard_rounded, color: iconTint, size: 28.r);
      default:
        return VowlCoinIcon.stack(size: 32.r, showShadow: false);
    }
  }

  // ---------------- Build ----------------

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    final user = _tryWatchAuthBloc(context)?.state.user;
    final isPremium = user?.hasActivePremium ?? false;
    final sheetBg = isMidnight ? Colors.black : tokens.surface;

    final sheetContent = PopScope(
      canPop: !_isProcessing,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_isProcessing) {
          _cancelProcessing();
        }
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
            border: Border(
              top: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : tokens.borderSubtle,
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.08),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
            child: Stack(
              children: [
                Column(
                  children: [
                    // Drag handle
                    SizedBox(height: 10.h),
                    Center(
                      child: Container(
                        width: 40.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.slate700 : AppColors.slate300,
                          borderRadius: BorderRadius.circular(2.r),
                        ),
                      ),
                    ),
                    SizedBox(height: 14.h),

                    // Clean header
                    _buildHeader(context, tokens, isDark, isMidnight),
                    SizedBox(height: 14.h),
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: tokens.divider,
                    ),

                    // Scrollable store catalog
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 28.h),
                        physics: const BouncingScrollPhysics(),
                        children: [
                          _buildMembershipBanner(
                            context: context,
                            tokens: tokens,
                            isDark: isDark,
                            isMidnight: isMidnight,
                            isPremium: isPremium,
                          ),
                          SizedBox(height: 22.h),

                          // Section title + live coin balance chip
                          _buildSectionHeader(
                            context: context,
                            tokens: tokens,
                            isDark: isDark,
                            isMidnight: isMidnight,
                            coins: user?.coins,
                          ),
                          SizedBox(height: 12.h),

                          if (InAppPurchaseService.isUserInIndia) ...[
                            _buildPaymentMethodSelector(
                              tokens: tokens,
                              isDark: isDark,
                              isMidnight: isMidnight,
                            ),
                            SizedBox(height: 14.h),
                          ],

                          if (_isLoadingPacks)
                            Column(
                              children: List.generate(
                                3,
                                (index) => Padding(
                                  padding: EdgeInsets.only(bottom: 12.h),
                                  child: ShimmerLoading.rounded(
                                    width: double.infinity,
                                    height: 92.h,
                                    borderRadius: 20,
                                  ),
                                ),
                              ),
                            )
                          else
                            ...List.generate(_activePacks.length, (index) {
                              final pack = _activePacks[index];
                              return Padding(
                                padding: EdgeInsets.only(bottom: 14.h),
                                child: _buildPackCard(
                                  context: context,
                                  tokens: tokens,
                                  isDark: isDark,
                                  isMidnight: isMidnight,
                                  pack: pack,
                                  index: index,
                                  delay: 120 + (index * 70),
                                  reduceMotion: reduceMotion,
                                ),
                              );
                            }),

                          SizedBox(height: 10.h),
                          _buildTermsAndPolicy(context, tokens),
                        ],
                      ),
                    ),
                  ],
                ),

                // Blocking processing overlay with cancel action
                if (_isProcessing)
                  Positioned.fill(
                    child: _buildProcessingOverlay(
                      context,
                      tokens,
                      isDark,
                      isMidnight,
                    ),
                  ),

                // In-sheet result overlay (Success or Failure/Verifying Notice)
                if (_paymentCompleted)
                  Positioned.fill(
                    child: _paymentSuccess
                        ? _buildSuccessOverlay(
                            context,
                            tokens,
                            isDark,
                            isMidnight,
                            reduceMotion,
                          )
                        : _buildFailureOverlay(
                            context,
                            tokens,
                            isDark,
                            isMidnight,
                            reduceMotion,
                          ),
                  ),

                // Celebratory confetti aligned top-center
                Align(
                  alignment: Alignment.topCenter,
                  child: ConfettiWidget(
                    confettiController: _confettiController,
                    blastDirectionality: BlastDirectionality.explosive,
                    shouldLoop: false,
                    colors: const [
                      AppColors.emerald500,
                      AppColors.indigo500,
                      AppColors.amber500,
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

    if (reduceMotion) return sheetContent;
    return sheetContent
        .animate()
        .fadeIn(duration: 240.ms)
        .moveY(begin: 24, end: 0, curve: Curves.easeOutCubic);
  }

  Widget _buildHeader(
    BuildContext context,
    AppColorTokens tokens,
    bool isDark,
    bool isMidnight,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Row(
        children: [
          Container(
            width: 44.r,
            height: 44.r,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.amber500.withValues(alpha: 0.14)
                  : AppColors.amber500.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: AppColors.amber500.withValues(alpha: isDark ? 0.30 : 0.25),
              ),
            ),
            child: Center(
              child: VowlCoinIcon.stack(size: 26.r, showShadow: false),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(
                    'store.premium_store_label',
                    fallback: 'PREMIUM STORE',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.indigo400 : AppColors.indigo600,
                    letterSpacing: 1.4,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  context.tr(
                    'store.stock_up',
                    fallback: 'Stock up on supplies!',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 19.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          ScaleButton(
            onTap: _isProcessing ? null : () => Navigator.pop(context),
            child: Container(
              width: 36.r,
              height: 36.r,
              decoration: BoxDecoration(
                color: isMidnight
                    ? AppColors.midnightSurface
                    : tokens.surfaceVariant,
                shape: BoxShape.circle,
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Icon(
                Icons.close_rounded,
                color: tokens.textSecondary,
                size: 18.r,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembershipBanner({
    required BuildContext context,
    required AppColorTokens tokens,
    required bool isDark,
    required bool isMidnight,
    required bool isPremium,
  }) {
    if (isPremium) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: isMidnight
              ? AppColors.midnightSurface
              : (isDark ? AppColors.emerald950.withValues(alpha: 0.4) : AppColors.emerald50),
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: AppColors.emerald500.withValues(alpha: isDark ? 0.35 : 0.25),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36.r,
              height: 36.r,
              decoration: const BoxDecoration(
                color: AppColors.emerald600,
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.shieldCheck,
                color: Colors.white,
                size: 18.r,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(
                      'premium.already_premium',
                      fallback: 'Pro Membership Active',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w800,
                      color: isDark ? AppColors.emerald400 : AppColors.emerald600,
                    ),
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    context.tr(
                      'store.ad_free_unlimited',
                      fallback: 'Ad-Free & Unlimited',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w500,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.verified_rounded,
              color: isDark ? AppColors.emerald400 : AppColors.emerald600,
              size: 20.r,
            ),
          ],
        ),
      );
    }

    return ScaleButton(
      onTap: _isProcessing
          ? null
          : () {
              _haptic?.selection();
              final router = GoRouter.of(context);
              Navigator.pop(context);
              router.push(AppRouter.premiumRoute);
            },
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.indigo600, AppColors.indigo500],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.16),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 46.r,
              height: 46.r,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Center(
                child: Icon(
                  Icons.workspace_premium_rounded,
                  color: Colors.white,
                  size: 26.r,
                ),
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(
                      'store.vowl_premium_label',
                      fallback: 'VOWL PREMIUM',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w800,
                      color: Colors.white.withValues(alpha: 0.90),
                      letterSpacing: 1.4,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    context.tr(
                      'store.ad_free_unlimited',
                      fallback: 'Ad-Free & Unlimited',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              width: 30.r,
              height: 30.r,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white,
                size: 14.r,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required BuildContext context,
    required AppColorTokens tokens,
    required bool isDark,
    required bool isMidnight,
    required int? coins,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            context.tr(
              'store.coins_and_keys_label',
              fallback: 'COINS & KEYS',
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w800,
              color: tokens.textSecondary,
              letterSpacing: 1.4,
            ),
          ),
        ),
        if (coins != null)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
            decoration: BoxDecoration(
              color: isMidnight
                  ? AppColors.midnightSurface
                  : tokens.surfaceVariant,
              borderRadius: BorderRadius.circular(999.r),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                VowlCoinIcon(size: 14.r),
                SizedBox(width: 5.w),
                Text(
                  NumberFormat.decimalPattern().format(coins),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPaymentMethodSelector({
    required AppColorTokens tokens,
    required bool isDark,
    required bool isMidnight,
  }) {
    final selectorSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : tokens.surfaceVariant);
    final activeSubtitle = _useGooglePlay
        ? context.tr(
            'premium.payment_google_play_subtitle',
            fallback: 'Includes local taxes & fees',
          )
        : context.tr(
            'premium.payment_razorpay_subtitle',
            fallback: 'Zero extra platform fees',
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 2.w, bottom: 8.h),
          child: Row(
            children: [
              Text(
                context.tr(
                  'premium.select_payment_method',
                  fallback: 'PAYMENT METHOD',
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  color: tokens.textTertiary,
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.3,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  activeSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    color: tokens.textSecondary,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.all(4.r),
          decoration: BoxDecoration(
            color: selectorSurface,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: tokens.borderSubtle),
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildPaymentMethodOption(
                  isGooglePlay: false,
                  tokens: tokens,
                  isDark: isDark,
                  isMidnight: isMidnight,
                  title: context.tr(
                    'premium.payment_razorpay',
                    fallback: 'UPI / Credit Card',
                  ),
                  icon: Icons.account_balance_wallet_rounded,
                  iconColor: isDark ? AppColors.indigo400 : AppColors.indigo600,
                ),
              ),
              SizedBox(width: 4.w),
              Expanded(
                child: _buildPaymentMethodOption(
                  isGooglePlay: true,
                  tokens: tokens,
                  isDark: isDark,
                  isMidnight: isMidnight,
                  title: context.tr(
                    Platform.isIOS
                        ? 'premium.payment_app_store'
                        : 'premium.payment_google_play',
                    fallback: Platform.isIOS
                        ? 'App Store'
                        : 'Google Play Billing',
                  ),
                  icon: Platform.isIOS
                      ? Icons.apple_rounded
                      : Icons.play_arrow_rounded,
                  iconColor:
                      isDark ? AppColors.emerald400 : AppColors.emerald600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodOption({
    required bool isGooglePlay,
    required AppColorTokens tokens,
    required bool isDark,
    required bool isMidnight,
    required String title,
    required IconData icon,
    required Color iconColor,
  }) {
    final isSelected = _useGooglePlay == isGooglePlay;
    final selectedBg = isMidnight
        ? AppColors.indigo950
        : (isDark ? AppColors.slate800 : Colors.white);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _isProcessing
          ? null
          : () {
              if (!isSelected) {
                _haptic?.selection();
                setState(() {
                  _useGooglePlay = isGooglePlay;
                });
              }
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 10.w),
        decoration: BoxDecoration(
          color: isSelected ? selectedBg : Colors.transparent,
          borderRadius: BorderRadius.circular(12.r),
          border: isSelected
              ? Border.all(
                  color: AppColors.indigo500.withValues(
                    alpha: isDark ? 0.45 : 0.30,
                  ),
                )
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? iconColor : tokens.textTertiary,
              size: 16.r,
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  color: isSelected ? tokens.textPrimary : tokens.textSecondary,
                  fontSize: 12.5.sp,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPackCard({
    required BuildContext context,
    required AppColorTokens tokens,
    required bool isDark,
    required bool isMidnight,
    required CoinPack pack,
    required int index,
    required int delay,
    required bool reduceMotion,
  }) {
    final title = context.tr(pack.titleKey, fallback: pack.titleFallback);
    final baseColor = _getColorFromHex(pack.colorHex);
    final readableAccent = _resolveReadableAccent(baseColor, isDark: isDark);
    final buttonBg = _resolvePillBackground(baseColor);
    final isThisProcessing = _isProcessing && _pendingPack?.id == pack.id;

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final borderColor = pack.isBestValue
        ? readableAccent.withValues(alpha: isDark ? 0.60 : 0.45)
        : tokens.borderSubtle;

    final badgeBg = _resolvePillBackground(AppColors.amber600);

    final cardBody = Padding(
      padding: EdgeInsets.only(top: pack.isBestValue ? 10.h : 0),
      child: ScaleButton(
        onTap: _isProcessing ? null : () => _onPackTap(pack),
        child: AnimatedOpacity(
          opacity: (_isProcessing && !isThisProcessing) ? 0.55 : 1.0,
          duration: const Duration(milliseconds: 180),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: borderColor,
                    width: pack.isBestValue ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    // Pack emblem box
                    Container(
                      width: 46.r,
                      height: 46.r,
                      decoration: BoxDecoration(
                        color: readableAccent.withValues(
                          alpha: isDark ? 0.16 : 0.10,
                        ),
                        borderRadius: BorderRadius.circular(13.r),
                        border: Border.all(
                          color: readableAccent.withValues(
                            alpha: isDark ? 0.28 : 0.18,
                          ),
                        ),
                      ),
                      child: Center(
                        child: _buildPackIcon(pack.iconName, readableAccent),
                      ),
                    ),
                    SizedBox(width: 12.w),

                    // Title + Coins / Keys breakdown
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 15.5.sp,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                          SizedBox(height: 5.h),
                          Wrap(
                            spacing: 10.w,
                            runSpacing: 4.h,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    VowlCoinIcon(size: 15.r),
                                    SizedBox(width: 4.w),
                                    Text(
                                      NumberFormat.decimalPattern().format(
                                        pack.coins,
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 13.5.sp,
                                        fontWeight: FontWeight.w700,
                                        color: tokens.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (pack.keys > 0)
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.key_rounded,
                                        color: isDark
                                            ? AppColors.amber400
                                            : AppColors.amber600,
                                        size: 14.r,
                                      ),
                                      SizedBox(width: 3.w),
                                      Text(
                                        '+${pack.keys}',
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 13.5.sp,
                                          fontWeight: FontWeight.w700,
                                          color: tokens.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),

                    // Accessible solid price pill — always pure Colors.white text
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: 64.w,
                        minHeight: 36.h,
                      ),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: buttonBg,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: isThisProcessing
                              ? VowlButtonSpinner(
                                  color: Colors.white,
                                  size: 18.r,
                                )
                              : Text(
                                  _resolvePriceText(pack, index),
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 14.5.sp,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Crisp Best Value badge with pure white text and zero text shadows
              if (pack.isBestValue)
                Positioned(
                  top: -10.h,
                  right: 16.w,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 3.5.h,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.local_fire_department_rounded,
                          color: Colors.white,
                          size: 11.r,
                        ),
                        SizedBox(width: 3.w),
                        Text(
                          context.tr(
                            'store.best_value',
                            fallback: 'BEST VALUE',
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 9.5.sp,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (reduceMotion) return cardBody;
    return cardBody
        .animate()
        .fadeIn(delay: delay.ms, duration: 220.ms)
        .moveY(begin: 12, end: 0, curve: Curves.easeOutCubic);
  }

  Widget _buildTermsAndPolicy(BuildContext context, AppColorTokens tokens) {
    final muted = tokens.textTertiary;

    return Column(
      children: [
        Text(
          context.tr(
            'store.coins_payment_note',
            fallback:
                'One-time payment for coins. Credited immediately to your balance.',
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
            _buildPolicyLink(
              label: context.tr('premium.terms', fallback: 'Terms'),
              urlString: AppUrls.termsOfService,
              color: muted,
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w),
              child: Text(
                '•',
                style: TextStyle(color: muted, fontSize: 10.sp),
              ),
            ),
            _buildPolicyLink(
              label: context.tr('premium.privacy', fallback: 'Privacy'),
              urlString: AppUrls.privacyPolicy,
              color: muted,
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w),
              child: Text(
                '•',
                style: TextStyle(color: muted, fontSize: 10.sp),
              ),
            ),
            _buildPolicyLink(
              label: context.tr(
                'premium.refund_policy',
                fallback: 'Refund Policy',
              ),
              urlString: AppUrls.refundPolicy,
              color: muted,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPolicyLink({
    required String label,
    required String urlString,
    required Color color,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(4.r),
      onTap: () {
        _haptic?.selection();
        final url = Uri.parse(urlString);
        try {
          launchUrl(
            url,
            mode: LaunchMode.externalApplication,
          ).catchError((_) => false);
        } catch (_) {}
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Outfit',
            color: color,
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
            decorationColor: color,
          ),
        ),
      ),
    );
  }

  // ---------------- Processing & Result Overlays ----------------

  Widget _buildProcessingOverlay(
    BuildContext context,
    AppColorTokens tokens,
    bool isDark,
    bool isMidnight,
  ) {
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? const Color(0xFF131A29) : Colors.white);

    return ColoredBox(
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
                color: AppColors.indigo500.withValues(alpha: isDark ? 0.35 : 0.22),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                VowlButtonSpinner(
                  color: isDark ? AppColors.indigo400 : AppColors.indigo600,
                  size: 36.r,
                ),
                SizedBox(height: 18.h),
                Text(
                  context.tr(
                    'premium.processing_title',
                    fallback: 'Processing Payment...',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    color: tokens.textPrimary,
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  context.tr(
                    'premium.processing_subtitle',
                    fallback: 'Please wait while we process your request',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    color: tokens.textSecondary,
                    fontSize: 13.sp,
                  ),
                ),
                SizedBox(height: 18.h),
                TextButton(
                  onPressed: _cancelProcessing,
                  child: Text(
                    context.tr('common.cancel', fallback: 'Cancel'),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      color: tokens.textSecondary,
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
    );
  }

  Widget _buildSuccessOverlay(
    BuildContext context,
    AppColorTokens tokens,
    bool isDark,
    bool isMidnight,
    bool reduceMotion,
  ) {
    final pack = _creditedPack;
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? const Color(0xFF131A29) : Colors.white);
    final infoBoxBg = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : const Color(0xFFF8FAFC);

    Widget iconBadge = Container(
      width: 78.r,
      height: 78.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppColors.emerald400, AppColors.emerald600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppColors.emerald500.withValues(alpha: 0.35),
          width: 2,
        ),
      ),
      child: Icon(
        LucideIcons.checkCircle2,
        color: Colors.white,
        size: 36.r,
      ),
    );
    if (!reduceMotion) {
      iconBadge = iconBadge.animate().scale(
        duration: 450.ms,
        curve: Curves.elasticOut,
      );
    }

    return ColoredBox(
      color: Colors.black.withValues(alpha: isDark ? 0.80 : 0.68),
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24.w),
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(maxWidth: 360.w),
            padding: EdgeInsets.all(24.r),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(
                color: AppColors.emerald500.withValues(
                  alpha: isDark ? 0.35 : 0.25,
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconBadge,
                SizedBox(height: 18.h),
                Text(
                  context.tr(
                    'store.purchase_success',
                    fallback: 'Purchase successful! Enjoy your items.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 19.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                    height: 1.25,
                  ),
                ),
                if (pack != null) ...[
                  SizedBox(height: 8.h),
                  Text(
                    context.tr(pack.titleKey, fallback: pack.titleFallback),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: tokens.textSecondary,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: infoBoxBg,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 16.w,
                      runSpacing: 8.h,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            VowlCoinIcon(size: 18.r),
                            SizedBox(width: 6.w),
                            Text(
                              '+${NumberFormat.decimalPattern().format(pack.coins)} ${context.tr('store.coins', fallback: 'Coins')}',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14.5.sp,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? AppColors.emerald400
                                    : AppColors.emerald600,
                              ),
                            ),
                          ],
                        ),
                        if (pack.keys > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.key_rounded,
                                size: 17.r,
                                color: isDark
                                    ? AppColors.amber400
                                    : AppColors.amber600,
                              ),
                              SizedBox(width: 5.w),
                              Text(
                                '+${pack.keys}',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 14.5.sp,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? AppColors.amber400
                                      : AppColors.amber600,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
                if (_transactionId != null && _transactionId!.isNotEmpty) ...[
                  SizedBox(height: 12.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: infoBoxBg,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Column(
                      children: [
                        Text(
                          context.tr(
                            'premium.transaction_id_label',
                            fallback: 'Transaction ID',
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: tokens.textTertiary,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          _transactionId!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                SizedBox(height: 20.h),
                SizedBox(
                  width: double.infinity,
                  child: ScaleButton(
                    onTap: () {
                      _haptic?.selection();
                      Navigator.pop(context);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      decoration: BoxDecoration(
                        color: AppColors.emerald600,
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child: Center(
                        child: Text(
                          context.tr(
                            'premium.cta_continue',
                            fallback: 'Continue',
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFailureOverlay(
    BuildContext context,
    AppColorTokens tokens,
    bool isDark,
    bool isMidnight,
    bool reduceMotion,
  ) {
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? const Color(0xFF131A29) : Colors.white);
    final accentColor = _isVerifyingNotice
        ? (isDark ? AppColors.amber400 : AppColors.amber600)
        : (isDark ? AppColors.rose500 : AppColors.rose700);
    final badgeBg = _isVerifyingNotice
        ? AppColors.amber600
        : AppColors.rose700;
    final helpBoxBg = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : const Color(0xFFF8FAFC);

    Widget iconBadge = Container(
      width: 78.r,
      height: 78.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: badgeBg,
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
          width: 2,
        ),
      ),
      child: Icon(
        _isVerifyingNotice
            ? Icons.schedule_rounded
            : LucideIcons.alertTriangle,
        color: Colors.white,
        size: 36.r,
      ),
    );
    if (!reduceMotion) {
      iconBadge = iconBadge.animate().scale(
        duration: 400.ms,
        curve: Curves.elasticOut,
      );
    }

    return ColoredBox(
      color: Colors.black.withValues(alpha: isDark ? 0.80 : 0.68),
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24.w),
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(maxWidth: 360.w),
            padding: EdgeInsets.all(24.r),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(
                color: accentColor.withValues(alpha: isDark ? 0.35 : 0.25),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconBadge,
                SizedBox(height: 18.h),
                Text(
                  _isVerifyingNotice
                      ? context.tr(
                          'store.premium_store_label',
                          fallback: 'PREMIUM STORE',
                        )
                      : context.tr(
                          'store.purchase_failed_title',
                          fallback: 'PURCHASE FAILED',
                        ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
                SizedBox(height: 10.h),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(14.r),
                  decoration: BoxDecoration(
                    color: helpBoxBg,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Text(
                    _errorMessage ??
                        context.tr(
                          'store.purchase_failed',
                          fallback: 'Purchase failed. Please try again.',
                        ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.sp,
                      height: 1.45,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
                GestureDetector(
                  onTap: () {
                    final uri = Uri(
                      scheme: 'mailto',
                      path: 'support@vowl.app',
                      queryParameters: {
                        'subject': 'Store Purchase Support',
                        if (_transactionId != null &&
                            _transactionId!.isNotEmpty)
                          'body': 'Reference: $_transactionId',
                      },
                    );
                    try {
                      launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      ).catchError((_) => false);
                    } catch (_) {}
                  },
                  child: Text(
                    '${context.tr('premium.need_help', fallback: 'Need help?')} support@vowl.app',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.indigo400 : AppColors.indigo600,
                    ),
                  ),
                ),
                SizedBox(height: 20.h),
                if (!_isVerifyingNotice && _lastAttemptedPack != null) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ScaleButton(
                      onTap: () {
                        final retryPack = _lastAttemptedPack!;
                        _onPackTap(retryPack);
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                        decoration: BoxDecoration(
                          color: AppColors.indigo600,
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        child: Center(
                          child: Text(
                            context.tr(
                              'premium.retry_button',
                              fallback: 'RETRY',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 14.5.sp,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 10.h),
                ],
                SizedBox(
                  width: double.infinity,
                  child: ScaleButton(
                    onTap: _dismissResultOverlay,
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 13.h),
                      decoration: BoxDecoration(
                        color: tokens.surfaceVariant,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(color: tokens.borderSubtle),
                      ),
                      child: Center(
                        child: Text(
                          context.tr('common.close', fallback: 'Close'),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
