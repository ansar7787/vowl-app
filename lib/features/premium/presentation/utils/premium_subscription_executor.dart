import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:vowl/core/services/in_app_purchase_service.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/payment_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/premium/domain/entities/subscription_plan.dart';
import 'package:vowl/features/premium/presentation/utils/premium_checkout_helper.dart';

/// Host callback bridge keeping [PremiumSubscriptionExecutor] decoupled (`<= 270` lines).
class PremiumCheckoutHost {
  final BuildContext Function() contextOf;
  final bool Function() isAlive;
  final PaymentService? paymentService;
  final AppLogger? logger;
  final VoidCallback startTimeout;
  final VoidCallback cancelTimeout;
  final VoidCallback onSuccessCelebration;
  final void Function({bool? processing, bool? completed, bool? success, bool? verifying, String? error, String? txnId}) setStatus;
  final void Function(String message) showInfoToast;
  final VoidCallback hapticError;

  const PremiumCheckoutHost({
    required this.contextOf,
    required this.isAlive,
    required this.paymentService,
    required this.logger,
    required this.startTimeout,
    required this.cancelTimeout,
    required this.onSuccessCelebration,
    required this.setStatus,
    required this.showInfoToast,
    required this.hapticError,
  });
}

class PremiumSubscriptionExecutor {
  final PremiumCheckoutHost host;
  bool cancelled = false;
  SubscriptionPlan? activePlan;

  PremiumSubscriptionExecutor(this.host);

  void _fail(String msg, {bool verifying = false, String? txnId}) {
    host.hapticError();
    host.setStatus(processing: false, completed: true, success: false, verifying: verifying, error: msg, txnId: txnId);
  }

  void _succeed(String? txnId) {
    host.contextOf().read<AuthBloc>().add(const AuthReloadUser());
    host.setStatus(processing: false, completed: true, success: true, txnId: txnId);
    host.onSuccessCelebration();
  }

  Future<void> startPurchase({required SubscriptionPlan plan, required int planIndex, required PaymentMethod method}) async {
    if (host.contextOf().read<AuthBloc>().state.user == null) return;
    cancelled = false;
    activePlan = plan;
    host.setStatus(processing: true, completed: false, verifying: false, error: null);

    if (!await PremiumCheckoutHelper.hasInternetAccess()) {
      if (!host.isAlive() || cancelled) return;
      _fail(host.contextOf().tr('premium.no_network', fallback: 'No internet connection. Please check your network and try again.'));
      return;
    }
    if (!host.isAlive() || cancelled) return;

    if (method == PaymentMethod.googlePlay) {
      await _startIap(plan, planIndex);
    } else {
      await _startRazorpay(plan, host.contextOf().read<AuthBloc>().state.user!.email);
    }
  }

  Future<void> _startIap(SubscriptionPlan plan, int planIndex) async {
    final iap = InAppPurchaseService.instance;
    final id = InAppPurchaseService.getPremiumProductId(planId: plan.id, planName: plan.name, days: plan.days, index: planIndex);
    final match = iap.products.where((p) => p.id == id).firstOrNull;
    if (match == null) {
      if (host.isAlive()) _fail(host.contextOf().tr('premium.error_product_unavailable', fallback: 'Product not available. Please try again later.'));
      return;
    }
    iap.onPurchaseSuccess = (p) {
      host.cancelTimeout();
      if (!host.isAlive() || cancelled) return;
      if (host.contextOf().read<AuthBloc>().state.user == null) {
        _fail(host.contextOf().tr('premium.error_session_expired', fallback: 'Session expired. Please restart the app.'));
        return;
      }
      _succeed(p.purchaseID);
    };
    iap.onPurchaseError = (e) { host.cancelTimeout(); if (host.isAlive()) _fail(e); };
    iap.onPurchaseCanceled = (_) { host.cancelTimeout(); if (host.isAlive()) host.setStatus(processing: false, completed: false); };
    try {
      await iap.buyProduct(match);
      if (host.isAlive() && !cancelled) host.startTimeout();
    } catch (_) {
      if (host.isAlive()) _fail(host.contextOf().tr('premium.error_product_not_found', fallback: 'Product not found'));
    }
  }

  Future<void> _startRazorpay(SubscriptionPlan plan, String email) async {
    final contact = await PremiumCheckoutHelper.resolveOrPromptContact(
      host.contextOf(),
      onBeforePrompt: () => host.setStatus(processing: false),
      onAfterPrompt: () => host.setStatus(processing: true),
    );
    if (contact == null || !host.isAlive() || cancelled) {
      if (host.isAlive()) host.setStatus(processing: false);
      return;
    }
    try {
      final opened = host.paymentService != null
          ? await host.paymentService!.purchaseSubscription(contact: contact, email: email, planId: plan.id, days: plan.days, planName: plan.name, currency: plan.currency)
          : false;
      if (!host.isAlive() || cancelled) return;
      if (opened) {
        host.startTimeout();
      } else {
        _fail(host.contextOf().tr('premium.error_checkout_failed', fallback: 'Could not open payment. Please try again later.'));
      }
    } catch (_) {
      if (host.isAlive()) _fail(host.contextOf().tr('premium.error_order_failed', fallback: 'Unable to create payment order. Please check your connection and try again.'));
    }
  }

  Future<void> restorePurchases() async {
    final iap = InAppPurchaseService.instance;
    host.setStatus(processing: true, completed: false, verifying: false);
    iap.onPurchaseRestored = () { if (host.isAlive()) _succeed(null); };
    iap.onPurchaseError = (e) { if (host.isAlive()) _fail(e); };
    try {
      await iap.restorePurchases();
      if (!host.isAlive()) return;
      Future<void>.delayed(const Duration(seconds: 4), () { if (host.isAlive()) host.setStatus(processing: false); });
    } catch (_) {
      if (!host.isAlive()) return;
      host.setStatus(processing: false);
      host.showInfoToast(host.contextOf().tr('premium.restore_none', fallback: 'No previous subscription found.'));
    }
  }

  Future<void> handleRazorpaySuccess(PaymentSuccessResponse res) async {
    host.cancelTimeout();
    final ps = host.paymentService;
    if (!host.isAlive() || ps == null || cancelled) return;
    if (host.contextOf().read<AuthBloc>().state.user == null) {
      _fail(host.contextOf().tr('premium.error_session_expired', fallback: 'Session expired. Please restart.'));
      return;
    }
    final days = activePlan?.days ?? 30;
    try {
      await ps.upgradeToPremium(orderId: res.orderId ?? '', paymentId: res.paymentId ?? '', signature: res.signature ?? '', days: days);
      if (host.isAlive() && !cancelled) _succeed(res.paymentId);
      return;
    } catch (e, st) {
      host.logger?.error('Initial upgrade failed, verifying Firestore', error: e, stackTrace: st);
    }

    host.contextOf().read<AuthBloc>().add(const AuthReloadUser());
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!host.isAlive() || cancelled) return;
    if (host.contextOf().read<AuthBloc>().state.user?.hasActivePremium == true) {
      _succeed(res.paymentId);
      return;
    }

    try {
      await ps.upgradeToPremium(orderId: res.orderId ?? '', paymentId: res.paymentId ?? '', signature: res.signature ?? '', days: days);
      if (host.isAlive() && !cancelled) _succeed(res.paymentId);
      return;
    } catch (_) {}

    _fail(
      host.contextOf().tr(
        'premium.payment_verifying_notice',
        args: [res.paymentId ?? 'N/A'],
        fallback: 'Payment received (Ref: ${res.paymentId}). Bank confirmed; Pro access activates shortly. Please do not pay again.',
      ),
      verifying: true,
      txnId: res.paymentId,
    );
  }

  void handleRazorpayFailure(PaymentFailureResponse res) {
    host.cancelTimeout();
    if (!host.isAlive() || cancelled) return;
    if (res.code == Razorpay.PAYMENT_CANCELLED) {
      host.setStatus(processing: false, completed: false);
      CustomSnackBar.show(context: host.contextOf(), message: host.contextOf().tr('premium.payment_cancelled', fallback: 'Payment cancelled.'), type: CustomSnackBarType.info);
      return;
    }
    _fail(res.message ?? host.contextOf().tr('premium.error_generic', fallback: 'Payment failed. Please try again.'));
  }

  void handleExternalWallet() {
    host.cancelTimeout();
    if (!host.isAlive() || cancelled) return;
    _fail(host.contextOf().tr('premium.external_wallet_info', fallback: 'External wallet selected. Your Pro access will activate shortly.'), verifying: true);
  }
}
