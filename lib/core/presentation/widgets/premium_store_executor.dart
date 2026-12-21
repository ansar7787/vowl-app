import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:vowl/core/services/in_app_purchase_service.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/coin_packs_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/payment_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/premium/presentation/utils/premium_checkout_helper.dart';

/// Host callback contract for [PremiumStoreExecutor] (`<= 230` lines total).
class StoreCheckoutHost {
  final BuildContext Function() contextOf;
  final bool Function() isAlive;
  final PaymentService? paymentService;
  final AppLogger? logger;
  final VoidCallback startTimeout;
  final VoidCallback cancelTimeout;
  final void Function(CoinPack pack, String? txnId) onPurchaseSuccess;
  final void Function(String msg, {bool verifying, String? txnId}) onPurchaseFailure;
  final void Function({bool? processing, CoinPack? pending}) setBusy;

  const StoreCheckoutHost({
    required this.contextOf,
    required this.isAlive,
    required this.paymentService,
    required this.logger,
    required this.startTimeout,
    required this.cancelTimeout,
    required this.onPurchaseSuccess,
    required this.onPurchaseFailure,
    required this.setBusy,
  });
}

class PremiumStoreExecutor {
  final StoreCheckoutHost host;
  bool cancelled = false;
  CoinPack? pendingPack;
  CoinPack? lastAttemptedPack;

  PremiumStoreExecutor(this.host);

  AuthBloc? _authBloc() {
    try {
      return host.contextOf().read<AuthBloc>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> startCheckout({
    required CoinPack pack,
    required int packIndex,
    required bool useGooglePlay,
  }) async {
    final user = _authBloc()?.state.user;
    if (user == null) return;

    cancelled = false;
    pendingPack = pack;
    lastAttemptedPack = pack;
    host.setBusy(processing: true, pending: pack);

    final hasInternet = await PremiumCheckoutHelper.hasInternetAccess();
    if (!host.isAlive() || cancelled) return;
    if (!hasInternet) {
      host.onPurchaseFailure(
        host.contextOf().tr(
          'premium.no_network',
          fallback: 'No internet connection. Please check your network and try again.',
        ),
      );
      return;
    }

    if (useGooglePlay) {
      await _startIap(pack, packIndex);
      return;
    }
    await _startRazorpay(pack, user.email);
  }

  Future<void> _startIap(CoinPack pack, int index) async {
    final iap = InAppPurchaseService.instance;
    final productId = InAppPurchaseService.getCoinPackProductId(
      packId: pack.id,
      coins: pack.coins,
      index: index,
    );
    ProductDetails? product = iap.products.where((p) => p.id == productId).firstOrNull ??
        iap.products.where((p) => p.id.contains('${pack.coins}')).firstOrNull;
    if (product == null) {
      host.onPurchaseFailure(
        host.contextOf().tr('store.product_not_found', fallback: 'Product not found. Please try again later.'),
      );
      return;
    }

    iap.onPurchaseSuccess = (purchase) {
      host.cancelTimeout();
      if (!host.isAlive() || cancelled) return;
      _authBloc()?.add(const AuthReloadUser());
      host.onPurchaseSuccess(pack, purchase.purchaseID);
    };
    iap.onPurchaseError = (error) {
      host.cancelTimeout();
      if (!host.isAlive() || cancelled) return;
      host.onPurchaseFailure(
        error.isNotEmpty
            ? error
            : host.contextOf().tr('store.purchase_failed', fallback: 'Purchase failed. Please try again.'),
      );
    };
    iap.onPurchaseCanceled = (_) {
      host.cancelTimeout();
      if (!host.isAlive() || cancelled) return;
      host.setBusy(processing: false, pending: null);
      CustomSnackBar.show(
        context: host.contextOf(),
        message: host.contextOf().tr('store.purchase_cancelled', fallback: 'Purchase cancelled.'),
        type: CustomSnackBarType.info,
      );
    };

    try {
      await iap.buyProduct(product);
      if (host.isAlive() && !cancelled) host.startTimeout();
    } catch (_) {
      if (!host.isAlive() || cancelled) return;
      host.onPurchaseFailure(
        host.contextOf().tr('premium.error_product_unavailable', fallback: 'Product unavailable.'),
      );
    }
  }

  Future<void> _startRazorpay(CoinPack pack, String email) async {
    final ps = host.paymentService;
    if (ps == null) {
      host.onPurchaseFailure(
        host.contextOf().tr('store.checkout_error', fallback: 'Could not open payment. Please try again.'),
      );
      return;
    }
    final contact = await PremiumCheckoutHelper.resolveOrPromptContact(
      host.contextOf(),
      onBeforePrompt: () => host.setBusy(processing: false),
      onAfterPrompt: () => host.setBusy(processing: true),
    );
    if (contact == null || !host.isAlive() || cancelled) {
      if (host.isAlive()) host.setBusy(processing: false, pending: null);
      return;
    }
    try {
      final title = host.contextOf().tr(pack.titleKey, fallback: pack.titleFallback);
      final order = await ps.createOrder(packId: pack.id);
      if (!host.isAlive() || cancelled) return;
      final launched = ps.openCheckout(
        amount: (order['amount'] as num).toDouble() / 100,
        contact: contact,
        email: email,
        orderId: order['orderId'] as String?,
        currency: order['currency'] as String? ?? 'INR',
        description: 'Vowl Store - $title',
      );
      if (launched) {
        host.startTimeout();
      } else {
        host.onPurchaseFailure(
          host.contextOf().tr('store.checkout_error', fallback: 'Could not open payment. Please try again.'),
        );
      }
    } catch (_) {
      if (!host.isAlive() || cancelled) return;
      host.onPurchaseFailure(
        host.contextOf().tr('store.order_error', fallback: 'Unable to process payment right now.'),
      );
    }
  }

  Future<void> handleRazorpaySuccess(PaymentSuccessResponse response) async {
    host.cancelTimeout();
    if (!host.isAlive() || cancelled) return;
    final pack = pendingPack ?? lastAttemptedPack;
    final ps = host.paymentService;
    if (pack == null || ps == null) {
      host.setBusy(processing: false, pending: null);
      return;
    }
    final ref = (response.paymentId?.isNotEmpty ?? false) ? response.paymentId! : (response.orderId ?? '');
    final initialCoins = _authBloc()?.state.user?.coins ?? 0;

    try {
      await ps.verifyCoinPurchase(
        orderId: response.orderId ?? '',
        paymentId: response.paymentId ?? '',
        signature: response.signature ?? '',
        coins: pack.coins,
        keys: pack.keys,
        packId: pack.id,
      );
      if (!host.isAlive() || cancelled) return;
      _authBloc()?.add(const AuthReloadUser());
      host.onPurchaseSuccess(pack, ref);
      return;
    } catch (e, st) {
      host.logger?.error('Initial verifyCoinPurchase failed', error: e, stackTrace: st);
    }

    _authBloc()?.add(const AuthReloadUser());
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!host.isAlive() || cancelled) return;
    if ((_authBloc()?.state.user?.coins ?? 0) > initialCoins) {
      host.onPurchaseSuccess(pack, ref);
      return;
    }

    try {
      await ps.verifyCoinPurchase(
        orderId: response.orderId ?? '',
        paymentId: response.paymentId ?? '',
        signature: response.signature ?? '',
        coins: pack.coins,
        keys: pack.keys,
        packId: pack.id,
      );
      if (!host.isAlive() || cancelled) return;
      _authBloc()?.add(const AuthReloadUser());
      host.onPurchaseSuccess(pack, ref);
      return;
    } catch (_) {}

    final refLabel = ref.isNotEmpty ? ref : 'unknown';
    host.onPurchaseFailure(
      host.contextOf().tr(
        'store.payment_verifying_notice',
        args: [refLabel],
        fallback:
            'Payment received (Ref: $refLabel). Your items will be added shortly. Please do not pay again.',
      ),
      verifying: true,
      txnId: ref,
    );
  }

  void handleRazorpayFailure(PaymentFailureResponse response) {
    host.cancelTimeout();
    if (!host.isAlive() || cancelled) return;
    if (response.code == Razorpay.PAYMENT_CANCELLED) {
      host.setBusy(processing: false, pending: null);
      CustomSnackBar.show(
        context: host.contextOf(),
        message: host.contextOf().tr('store.purchase_cancelled', fallback: 'Purchase cancelled.'),
        type: CustomSnackBarType.info,
      );
      return;
    }
    host.onPurchaseFailure(
      response.message?.isNotEmpty == true
          ? response.message!
          : host.contextOf().tr('store.purchase_failed', fallback: 'Purchase failed. Please try again.'),
    );
  }
}
