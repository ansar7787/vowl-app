import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/core/utils/payment_service.dart';
import 'package:vowl/core/utils/coin_packs_service.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:vowl/core/services/in_app_purchase_service.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vowl/core/presentation/widgets/contact_phone_bottom_sheet.dart';

/// Bottom sheet presenting currency packs and subscription plans for in-app purchase.
class PremiumStoreBottomSheet extends StatefulWidget {
  const PremiumStoreBottomSheet({super.key});

  static Future<void> show({
    required BuildContext context,
  }) {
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
  late final PaymentService? _paymentService =
      di.sl.isRegistered<PaymentService>() ? di.sl<PaymentService>() : null;
  HapticService? get _haptic =>
      di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;
  AppLogger? get _logger =>
      di.sl.isRegistered<AppLogger>() ? di.sl<AppLogger>() : null;
  bool _isProcessing = false;
  CoinPack? _pendingPack;
  List<CoinPack> _activePacks = [];
  bool _isLoadingPacks = true;
  late bool _useGooglePlay;
  Timer? _paymentTimeout;

  late final ValueNotifier<int> _stateHash = ValueNotifier(0);

  void _updateState() {
    if (mounted) _stateHash.value++;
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

  void _handlePaymentTimeout() {
    _haptic?.error();
    if (mounted) {
      _isProcessing = false;
      _pendingPack = null;
      _updateState();
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'premium.error_timeout',
          fallback: 'Payment request timed out. Please try again.',
        ),
        type: CustomSnackBarType.error,
      );
    }
  }

  static const List<CoinPack> _fallbackPacks = [
    CoinPack(
      id: 'starter_pack',
      titleKey: 'store.starter_pack',
      titleFallback: 'Starter Pack',
      coins: 500,
      keys: 0,
      price: 9,
      iconName: 'monetization_on_rounded',
      colorHex: '#FFC107',
      displayOrder: 0,
    ),
    CoinPack(
      id: 'explorer_pack',
      titleKey: 'store.explorer_pack',
      titleFallback: 'Explorer Pack',
      coins: 1200,
      keys: 2,
      price: 19,
      iconName: 'explore_rounded',
      colorHex: '#3B82F6',
      displayOrder: 1,
    ),
    CoinPack(
      id: 'master_pack',
      titleKey: 'store.master_pack',
      titleFallback: 'Master Pack',
      coins: 4000,
      keys: 8,
      price: 29,
      iconName: 'diamond_rounded',
      colorHex: '#EC4899',
      isBestValue: true,
      displayOrder: 2,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _useGooglePlay = !InAppPurchaseService.isUserInIndia;
    _paymentService?.init(
      onSuccess: _handlePaymentSuccess,
      onFailure: _handlePaymentFailure,
      onExternalWallet: _handleExternalWallet,
    );
    _loadDynamicPacks();
  }

  Future<void> _loadDynamicPacks() async {
    if (!di.sl.isRegistered<CoinPacksService>()) {
      if (mounted) {
        _activePacks = _fallbackPacks;
        _isLoadingPacks = false;
        _updateState();
      }
      return;
    }
    try {
      final packs = await di.sl<CoinPacksService>().fetchPacks();
      if (mounted) {
        _activePacks = packs.isNotEmpty ? packs : _fallbackPacks;
        _isLoadingPacks = false;
        _updateState();
      }
    } catch (e) {
      _logger?.warning(
        'Failed to load dynamic coin packs, falling back to local defaults.',
      );
      if (mounted) {
        _activePacks = _fallbackPacks;
        _isLoadingPacks = false;
        _updateState();
      }
    }
  }

  @override
  void dispose() {
    _paymentTimeout?.cancel();
    final iap = InAppPurchaseService.instance;
    iap.onPurchaseSuccess = null;
    iap.onPurchaseError = null;
    iap.onPurchaseCanceled = null;
    iap.onPurchaseRestored = null;
    _stateHash.dispose();
    // NOTE: Do NOT call _paymentService.dispose() here.
    // PaymentService is a DI singleton -- disposing it here would destroy
    // the Razorpay instance for ALL other screens. Each widget's init()
    // already re-creates the Razorpay instance safely.
    super.dispose();
  }

  // ---------------- Payment Handlers ----------------

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    _cancelPaymentTimeout();
    final pack = _pendingPack;
    final paymentService = _paymentService;
    if (pack == null || paymentService == null || !mounted) return;

    _haptic?.success();
    if (di.sl.isRegistered<SoundService>()) {
      di.sl<SoundService>().playCoinTally(count: 8);
    }

    final int initialCoins = context.read<AuthBloc>().state.user?.coins ?? 0;

    // 1. Initial attempt to verify coin purchase on backend
    try {
      await paymentService.verifyCoinPurchase(
        orderId: response.orderId ?? '',
        paymentId: response.paymentId ?? '',
        signature: response.signature ?? '',
        coins: pack.coins,
        keys: pack.keys,
        packId: pack.id,
      );

      // Successfully granted by backend! Refresh the user profile to show updated balances
      if (mounted) {
        context.read<AuthBloc>().add(const AuthRefreshUser());
        context.read<AuthBloc>().add(const AuthReloadUser());
        _isProcessing = false;
        _pendingPack = null;
        _updateState();
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'store.purchase_success',
            fallback: 'Purchase successful! Enjoy your items.',
          ),
          type: CustomSnackBarType.success,
        );
      }
      return;
    } catch (e, stackTrace) {
      _logger?.error(
        'Initial verifyCoinPurchase call failed, executing resilient verification',
        error: e,
        stackTrace: stackTrace,
      );

      // Check if Firestore already updated behind the scenes
      if (mounted) {
        context.read<AuthBloc>().add(const AuthReloadUser());
      }
      await Future.delayed(const Duration(milliseconds: 1200));
      if (!mounted) return;

      final currentCoins = context.read<AuthBloc>().state.user?.coins ?? 0;
      if (currentCoins > initialCoins) {
        _logger?.debug(
          'Coins updated in Firestore. Marking purchase as success.',
        );
        _isProcessing = false;
        _pendingPack = null;
        _updateState();
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'store.purchase_success',
            fallback: 'Purchase successful! Enjoy your items.',
          ),
          type: CustomSnackBarType.success,
        );
        return;
      }

      // Retry verification once with backoff (cloud function is idempotent)
      try {
        await paymentService.verifyCoinPurchase(
          orderId: response.orderId ?? '',
          paymentId: response.paymentId ?? '',
          signature: response.signature ?? '',
          coins: pack.coins,
          keys: pack.keys,
          packId: pack.id,
        );
        if (mounted) {
          context.read<AuthBloc>().add(const AuthRefreshUser());
          context.read<AuthBloc>().add(const AuthReloadUser());
          _isProcessing = false;
          _pendingPack = null;
          _updateState();
          CustomSnackBar.show(
            context: context,
            message: context.tr(
              'store.purchase_success',
              fallback: 'Purchase successful! Enjoy your items.',
            ),
            type: CustomSnackBarType.success,
          );
          return;
        }
      } catch (retryError) {
        _logger?.error(
          'verifyCoinPurchase retry also failed',
          error: retryError,
        );
      }

      // Final check
      if (mounted) {
        context.read<AuthBloc>().add(const AuthReloadUser());
      }
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;

      if ((context.read<AuthBloc>().state.user?.coins ?? 0) > initialCoins) {
        _isProcessing = false;
        _pendingPack = null;
        _updateState();
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'store.purchase_success',
            fallback: 'Purchase successful! Enjoy your items.',
          ),
          type: CustomSnackBarType.success,
        );
        return;
      }

      // Reassuring notice: payment confirmed by bank, don't double charge user
      if (mounted) {
        _isProcessing = false;
        _pendingPack = null;
        _updateState();
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'store.payment_verifying_notice',
            args: [response.paymentId ?? 'N/A'],
            fallback:
                'Payment received (Ref: ${response.paymentId}). Your transaction was confirmed by your bank, but server synchronization is delayed. Your items will be added shortly. Please do not pay again.',
          ),
          type: CustomSnackBarType.info,
        );
      }
    }

    _pendingPack = null;
  }

  void _handlePaymentFailure(PaymentFailureResponse response) {
    _cancelPaymentTimeout();
    _pendingPack = null;
    if (mounted) {
      _isProcessing = false;
      _updateState();
      if (response.code == Razorpay.PAYMENT_CANCELLED) {
        _haptic?.light();
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'store.purchase_cancelled',
            fallback: 'Purchase cancelled.',
          ),
          type: CustomSnackBarType.info,
        );
      } else {
        _haptic?.error();
        CustomSnackBar.show(
          context: context,
          message:
              response.message ??
              context.tr(
                'store.purchase_failed',
                fallback: 'Purchase failed. Please try again.',
              ),
          type: CustomSnackBarType.error,
        );
      }
    }
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    _cancelPaymentTimeout();
    _pendingPack = null;
    if (mounted) {
      _isProcessing = false;
      _updateState();
    }
  }

  // ---------------- Purchase Flow ----------------

  Future<void> _onPackTap(CoinPack pack) async {
    if (_isProcessing) return;

    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;

    _haptic?.selection();

    _isProcessing = true;
    _updateState();
    _pendingPack = pack;

    final packTitle = context.tr(pack.titleKey, fallback: pack.titleFallback);

    if (_useGooglePlay) {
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
        if (!mounted) return;
        _isProcessing = false;
        _updateState();
        _pendingPack = null;
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'store.product_not_found',
            fallback: 'Product not found. Please try again later.',
          ),
          type: CustomSnackBarType.error,
        );
        return;
      }

      try {
        iap.onPurchaseSuccess = (purchase) {
          _cancelPaymentTimeout();
          if (!mounted) return;
          _haptic?.success();
          if (di.sl.isRegistered<SoundService>()) {
            di.sl<SoundService>().playCoinTally(count: 8);
          }
          context.read<AuthBloc>().add(const AuthRefreshUser());
          context.read<AuthBloc>().add(const AuthReloadUser());
          _isProcessing = false;
          _updateState();
          _pendingPack = null;
          CustomSnackBar.show(
            context: context,
            message: context.tr(
              'store.purchase_success',
              fallback: 'Purchase successful! Enjoy your items.',
            ),
            type: CustomSnackBarType.success,
          );
        };
        iap.onPurchaseError = (error) {
          _cancelPaymentTimeout();
          if (!mounted) return;
          _haptic?.error();
          _isProcessing = false;
          _updateState();
          _pendingPack = null;
          CustomSnackBar.show(
            context: context,
            message: error,
            type: CustomSnackBarType.error,
          );
        };
        iap.onPurchaseCanceled = (message) {
          _cancelPaymentTimeout();
          if (!mounted) return;
          _isProcessing = false;
          _updateState();
          _pendingPack = null;
          _haptic?.light();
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
        _startPaymentTimeout();
      } catch (e) {
        if (!mounted) return;
        _isProcessing = false;
        _updateState();
        _pendingPack = null;
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'store.product_not_found',
            fallback: 'Product not found',
          ),
          type: CustomSnackBarType.error,
        );
      }
      return;
    }

    final paymentService = _paymentService;
    if (paymentService == null) {
      if (!mounted) return;
      _isProcessing = false;
      _updateState();
      _pendingPack = null;
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'store.checkout_error',
          fallback: 'Could not open payment. Please try again.',
        ),
        type: CustomSnackBarType.error,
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
        _isProcessing = false;
        _updateState();

        final enteredPhone = await ContactPhoneBottomSheet.show(context);
        if (enteredPhone == null) {
          // User cancelled the prompt
          _pendingPack = null;
          return;
        }
        contact = enteredPhone;
        if (contact.isNotEmpty) {
          await prefs.setString('user_payment_contact', contact);
        }

        if (!mounted) return;
        _isProcessing = true;
        _updateState();
      }

      final orderData = await paymentService.createOrder(packId: pack.id);
      final orderId = orderData['orderId'] as String;
      final serverAmount = (orderData['amount'] as num).toDouble() / 100;
      final serverCurrency = orderData['currency'] as String? ?? 'INR';

      final success = paymentService.openCheckout(
        amount: serverAmount,
        contact: contact,
        email: user.email,
        orderId: orderId,
        currency: serverCurrency,
        description: 'Vowl Store - $packTitle',
      );

      if (success) {
        _startPaymentTimeout();
      } else {
        if (mounted) {
          _isProcessing = false;
          _updateState();
          _pendingPack = null;
          CustomSnackBar.show(
            context: context,
            message: context.tr(
              'store.checkout_error',
              fallback: 'Could not open payment. Please try again.',
            ),
            type: CustomSnackBarType.error,
          );
        }
      }
    } catch (e) {
      _logger?.error('Razorpay order creation failed', error: e);
      if (mounted) {
        _isProcessing = false;
        _updateState();
        _pendingPack = null;
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'store.order_error',
            fallback:
                'Unable to process payment right now. Please try again later.',
          ),
          type: CustomSnackBarType.error,
        );
      }
    }
  }

  IconData _getIconFromName(String iconName) {
    switch (iconName) {
      case 'monetization_on_rounded':
      case 'coins':
        return LucideIcons.coins;
      case 'explore_rounded':
        return Icons.explore_rounded;
      case 'diamond_rounded':
        return Icons.diamond_rounded;
      case 'shopping_bag_rounded':
        return Icons.shopping_bag_rounded;
      case 'card_giftcard_rounded':
        return Icons.card_giftcard_rounded;
      default:
        return LucideIcons.coins;
    }
  }

  Color _getColorFromHex(String hexColor) {
    hexColor = hexColor.toUpperCase().replaceAll("#", "");
    if (hexColor.length == 6) {
      hexColor = "FF$hexColor";
    }
    return Color(int.tryParse(hexColor, radix: 16) ?? 0xFFFFC107);
  }

  // ---------------- Build ----------------

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    return ValueListenableBuilder<int>(
      valueListenable: _stateHash,
      builder: (context, _, child) {
        final upsellCard = _buildPremiumUpsell(context, isDark);
        final sectionLabel = Text(
          context.tr(
            'store.coins_and_keys_label',
            fallback: 'COINS & KEYS',
          ),
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 14.sp,
            fontWeight: FontWeight.w800,
            color: isDark ? AppColors.slate400 : AppColors.slate600,
            letterSpacing: 1.5,
          ),
        );
        final sheetContent = PopScope(
          canPop: !_isProcessing,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (_isProcessing) {
              _cancelPaymentTimeout();
              _isProcessing = false;
              _pendingPack = null;
              _updateState();
              return;
            }
          },
          child: Container(
            height: MediaQuery.of(context).size.height * 0.85,
            decoration: BoxDecoration(
              color: isMidnight
                  ? Colors.black
                  : (isDark ? AppColors.slate900 : AppColors.white),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(40.r),
              ),
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 40,
                  offset: const Offset(0, -10),
                ),
              ],
            ),
            child: Column(
              children: [
                // Handle
                Center(
                  child: Container(
                    margin: EdgeInsets.only(top: 12.h, bottom: 20.h),
                    width: 48.w,
                    height: 5.h,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : AppColors.slate300,
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),

                // Header
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(12.r),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.indigo500,
                              AppColors.violet500,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: Colors.white,
                          size: 28.r,
                        ),
                      ),
                      SizedBox(width: 16.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr(
                                'store.premium_store_label',
                                fallback: 'PREMIUM STORE',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w800,
                                color: AppColors.violet500,
                                letterSpacing: 2,
                              ),
                            ),
                            Text(
                              context.tr(
                                'store.stock_up',
                                fallback: 'Stock up on supplies!',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 22.sp,
                                fontWeight: FontWeight.w900,
                                color: isDark
                                    ? Colors.white
                                    : AppColors.slate900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ScaleButton(
                        onTap: _isProcessing
                            ? null
                            : () => Navigator.pop(context),
                        child: Container(
                          padding: EdgeInsets.all(8.r),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white10
                                : Colors.black.withValues(alpha: 0.05),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            color: isDark
                                ? Colors.white70
                                : AppColors.slate600,
                            size: 20.r,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 24.h),

                // Content
                Expanded(
                  child: Stack(
                    children: [
                      ListView(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        physics: const BouncingScrollPhysics(),
                        children: [
                          // Vowl Premium Subscription Upsell
                          reduceMotion
                              ? upsellCard
                              : upsellCard
                                    .animate()
                                    .fadeIn()
                                    .moveX(begin: -20, end: 0, delay: 100.ms),

                          SizedBox(height: 24.h),

                          reduceMotion
                              ? sectionLabel
                              : sectionLabel.animate().fadeIn(delay: 200.ms),

                          SizedBox(height: 16.h),
                          _buildPaymentMethodSelector(isDark),
                          SizedBox(height: 8.h),

                          if (_isLoadingPacks)
                            Column(
                              children: List.generate(
                                3,
                                (index) => Padding(
                                  padding: EdgeInsets.only(bottom: 16.h),
                                  child: ShimmerLoading.rounded(
                                    width: double.infinity,
                                    height: 100.h,
                                    borderRadius: 24,
                                  ),
                                ),
                              ),
                            )
                          else
                            // Real coin packs
                            ...List.generate(_activePacks.length, (
                              index,
                            ) {
                              final pack = _activePacks[index];
                              return Padding(
                                padding: EdgeInsets.only(bottom: 16.h),
                                child: _buildPackCard(
                                  context: context,
                                  isDark: isDark,
                                  pack: pack,
                                  delay: 300 + (index * 100),
                                ),
                              );
                            }),

                          SizedBox(height: 20.h),
                          _buildTermsAndPolicy(context, isDark),
                          SizedBox(
                            height:
                                36.h +
                                (MediaQuery.of(context).viewPadding.bottom > 0
                                    ? MediaQuery.of(context).viewPadding.bottom
                                    : MediaQuery.paddingOf(context).bottom),
                          ),
                        ],
                      ),
                      if (_isProcessing)
                        Positioned.fill(
                          child: Container(
                            color: Colors.black54,
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                  SizedBox(height: 12.h),
                                  Text(
                                    context.tr(
                                      'store.processing',
                                      fallback: 'Processing purchase...',
                                    ),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
        return reduceMotion
            ? sheetContent
            : sheetContent
                  .animate()
                  .fadeIn(duration: 300.ms)
                  .moveY(begin: 40, end: 0, curve: Curves.easeOutCubic);
      },
    );
  }

  Widget _buildPremiumUpsell(BuildContext context, bool isDark) {
    return ScaleButton(
      onTap: () {
        final router = GoRouter.of(context);
        Navigator.pop(context);
        router.push(AppRouter.premiumRoute);
      },
      child: Container(
        padding: EdgeInsets.all(20.r),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.indigo500, AppColors.violet500],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24.r),
          boxShadow: [
            BoxShadow(
              color: AppColors.indigo500.withValues(alpha: 0.4),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56.r,
              height: 56.r,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  Icons.star_rounded,
                  color: Colors.white,
                  size: 32.r,
                ),
              ),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(
                      'store.vowl_premium_label',
                      fallback: 'VOWL PREMIUM',
                    ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w900,
                      color: Colors.white.withValues(alpha: 0.85),
                      letterSpacing: 2,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    context.tr(
                      'store.ad_free_unlimited',
                      fallback: 'Ad-Free & Unlimited',
                    ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white,
              size: 20.r,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTermsAndPolicy(BuildContext context, bool isDark) {
    final muted = isDark ? Colors.white60 : AppColors.slate600;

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
        SizedBox(height: 8.h),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(4.r),
              onTap: () {
                _haptic?.selection();
                final url = Uri.parse(
                  AppUrls.termsOfService,
                );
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
              onTap: () {
                _haptic?.selection();
                final url = Uri.parse(
                  AppUrls.privacyPolicy,
                );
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
              onTap: () {
                _haptic?.selection();
                final url = Uri.parse(
                  AppUrls.refundPolicy,
                );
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

  Widget _buildPaymentMethodSelector(bool isDark) {
    if (!InAppPurchaseService.isUserInIndia) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.w),
          child: Text(
            context.tr(
              'premium.select_payment_method',
              fallback: 'PAYMENT METHOD',
            ),
            style: TextStyle(
              fontFamily: 'Outfit',
              color: isDark ? AppColors.slate400 : AppColors.slate600,
              fontSize: 11.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
        ),
        SizedBox(height: 12.h),
        Container(
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.midnightNavy
                : Colors.white,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : AppColors.slate200,
              width: 1,
            ),
            boxShadow: isDark
                ? []
                : [
                    BoxShadow(
                      color: AppColors.slate200.withValues(alpha: 0.5),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            children: [
              _buildPaymentMethodOption(
                isGooglePlay: false,
                isDark: isDark,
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
              _buildPaymentMethodOption(
                isGooglePlay: true,
                isDark: isDark,
                title: context.tr(
                  'premium.payment_google_play',
                  fallback: 'Google Play Billing',
                ),
                subtitle: context.tr(
                  'premium.payment_google_play_subtitle',
                  fallback: 'Includes local taxes & fees',
                ),
                icon: Icons.play_arrow_rounded,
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
    );
  }

  Widget _buildPaymentMethodOption({
    required bool isGooglePlay,
    required bool isDark,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool isFirst,
    required bool isLast,
  }) {
    final isSelected = _useGooglePlay == isGooglePlay;
    return GestureDetector(
      onTap: () {
        if (!isSelected) {
          _haptic?.selection();
          setState(() {
            _useGooglePlay = isGooglePlay;
          });
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 16.w),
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

  Widget _buildPackCard({
    required BuildContext context,
    required bool isDark,
    required CoinPack pack,
    required int delay,
  }) {
    final title = context.tr(pack.titleKey, fallback: pack.titleFallback);
    final color = _getColorFromHex(pack.colorHex);
    final isLightColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.light;
    final buttonFgColor = isLightColor ? AppColors.slate900 : Colors.white;
    final iconTint = (!isDark && isLightColor) ? AppColors.goldInk : color;

    return ScaleButton(
          onTap: _isProcessing ? null : () => _onPackTap(pack),
          child: AnimatedOpacity(
            opacity: _isProcessing ? 0.6 : 1.0,
            duration: const Duration(milliseconds: 200),
            child: Container(
              padding: EdgeInsets.all(20.r),
              decoration: BoxDecoration(
                color:
                    (isDark &&
                        Theme.of(context).scaffoldBackgroundColor ==
                            Colors.black)
                    ? AppColors.midnightSurface
                    : (isDark ? AppColors.midnightNavy : Colors.white),
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(
                  color: pack.isBestValue
                      ? color
                      : ((isDark &&
                                Theme.of(context).scaffoldBackgroundColor ==
                                    Colors.black)
                            ? Colors.white.withValues(alpha: 0.12)
                            : (isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : AppColors.slate200)),
                  width: pack.isBestValue ? 2.w : 1.w,
                ),
                boxShadow: [
                  if (pack.isBestValue)
                    BoxShadow(
                      color: color.withValues(alpha: 0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    )
                  else
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                ],
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Row(
                    children: [
                      // Icon Box
                      Container(
                        width: 60.r,
                        height: 60.r,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        child: Center(
                          child: Icon(
                            _getIconFromName(pack.iconName),
                            color: iconTint,
                            size: 32.r,
                          ),
                        ),
                      ),
                      SizedBox(width: 16.w),

                      // Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? Colors.white
                                    : AppColors.slate900,
                              ),
                            ),
                            SizedBox(height: 6.h),
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.coins,
                                  color: isDark
                                      ? AppColors.goldLight
                                      : AppColors.goldSolid,
                                  size: 14.r,
                                ),
                                SizedBox(width: 4.w),
                                Text(
                                  NumberFormat('#,###').format(pack.coins),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? AppColors.slate300
                                        : AppColors.slate700,
                                  ),
                                ),
                                if (pack.keys > 0) ...[
                                  SizedBox(width: 12.w),
                                  Icon(
                                    Icons.key_rounded,
                                    color: isDark
                                        ? AppColors.goldLight
                                        : AppColors.goldSolid,
                                    size: 14.r,
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    '${pack.keys}',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? AppColors.slate300
                                          : AppColors.slate700,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Price Button
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Builder(
                          builder: (context) {
                            // For Google Play, show the actual localized price
                            // from the product details (correct currency symbol).
                            // For Razorpay (India), show ₹ price from Firestore.
                            String priceText;
                            if (_useGooglePlay) {
                              final productId =
                                  InAppPurchaseService.getCoinPackProductId(
                                    packId: pack.id,
                                    coins: pack.coins,
                                    index: _activePacks.indexOf(pack),
                                  );
                              final iap = InAppPurchaseService.instance;
                              final match = iap.products.where(
                                (p) => p.id == productId,
                              );
                              priceText = match.isNotEmpty
                                  ? match.first.price
                                  : (_useGooglePlay && match.isEmpty
                                        ? '...'
                                        : '₹${pack.price.toInt()}');
                            } else {
                              priceText = '₹${pack.price.toInt()}';
                            }
                            return Text(
                              priceText,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w800,
                                color: buttonFgColor,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),

                  // Best Value Badge
                  if (pack.isBestValue)
                    Positioned(
                      top: -30.h,
                      right: 10.w,
                      child:
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: AppColors.goldGradient,
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(8.r),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.goldSolid.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.local_fire_department_rounded,
                                  color: Colors.white,
                                  size: 12.r,
                                  shadows: const [
                                    Shadow(
                                      color: AppColors.goldShadow,
                                      offset: Offset(0, 1),
                                      blurRadius: 2,
                                    ),
                                  ],
                                ),
                                SizedBox(width: 4.w),
                                Text(
                                  context.tr(
                                    'store.best_value',
                                    fallback: 'BEST VALUE',
                                  ),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    shadows: const [
                                      Shadow(
                                        color: AppColors.goldShadow,
                                        offset: Offset(0, 1),
                                        blurRadius: 2,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ).animate().scale(
                            delay: (delay + 300).ms,
                            curve: Curves.elasticOut,
                          ),
                    ),
                ],
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(delay: delay.ms)
        .moveY(begin: 20, end: 0, curve: Curves.easeOutCubic);
  }
}
