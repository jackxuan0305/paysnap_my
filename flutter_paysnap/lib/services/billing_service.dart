import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paysnap_my/core/config.dart';

/// Typed billing failure carrying a localization key for clean user messaging.
class BillingException implements Exception {
  final String messageKey;

  const BillingException(this.messageKey);

  @override
  String toString() => messageKey;
}

/// Zero-backend one-time Lifetime Pro unlock adapted from IDSnap MY.
class BillingService extends ChangeNotifier {
  static const _isProKey = 'paysnap_is_pro_lifetime';
  bool _revenueCatReady = false;
  bool _isPro = false;
  bool _disposed = false;
  String? _lifetimePriceLabel;
  Future<void>? _initFuture;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  bool get isPro => _isPro;
  bool get isRevenueCatConfigured => _revenueCatReady;
  String get lifetimePriceLabel =>
      _lifetimePriceLabel ?? 'RM ${AppConfig.lifetimePriceMyr.toStringAsFixed(2)}';

  Future<void> init() {
    return _initFuture ??= _initImpl();
  }

  Future<void> _initImpl() async {
    final prefs = await SharedPreferences.getInstance();
    _isPro = prefs.getBool(_isProKey) ?? false;

    final key = (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
        ? AppConfig.revenueCatAppleKey
        : ((!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
            ? AppConfig.revenueCatGoogleKey
            : '');

    if (key.isEmpty) {
      _revenueCatReady = false;
      _safeNotify();
      return;
    }

    try {
      await Purchases.configure(PurchasesConfiguration(key));
      _revenueCatReady = true;
      await syncEntitlements();
      await refreshStorePrices();
    } catch (e) {
      debugPrint('[GajiMate][Billing] init failed: $e');
      _revenueCatReady = false;
      _safeNotify();
    }
  }

  Package? _findLifetimePackage(Offering current) {
    if (current.lifetime != null) return current.lifetime;
    for (final pkg in current.availablePackages) {
      final id = pkg.identifier.toLowerCase();
      if (pkg.packageType == PackageType.lifetime ||
          id == r'$rc_lifetime' ||
          id == 'lifetime') {
        return pkg;
      }
    }
    return null;
  }

  Future<bool> refreshStorePrices() async {
    if (!_revenueCatReady) return false;
    try {
      final offerings = await Purchases.getOfferings();
      final current = offerings.current;
      if (current == null) return false;
      final pkg = _findLifetimePackage(current);
      if (pkg == null) return false;
      final priceStr = pkg.storeProduct.priceString.trim();
      if (priceStr.isNotEmpty && priceStr != _lifetimePriceLabel) {
        _lifetimePriceLabel = priceStr;
        _safeNotify();
        return true;
      }
      return priceStr.isNotEmpty;
    } catch (e) {
      debugPrint('[GajiMate][Billing] price refresh failed: $e');
      return false;
    }
  }

  Future<void> syncEntitlements() async {
    if (!_revenueCatReady) return;
    try {
      final info = await Purchases.getCustomerInfo();
      await _applyCustomerInfo(info);
    } catch (_) {
      // Keep cached unlock status while offline.
    }
  }

  Future<bool> _applyCustomerInfo(CustomerInfo info) async {
    final unlocked = info.entitlements.active.containsKey(AppConfig.proEntitlementId);
    _isPro = unlocked;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isProKey, unlocked);
    _safeNotify();
    return unlocked;
  }

  BillingException _mapPurchaseError(PurchasesErrorCode code) {
    switch (code) {
      case PurchasesErrorCode.networkError:
      case PurchasesErrorCode.offlineConnectionError:
        return const BillingException('billing_err_network');
      case PurchasesErrorCode.configurationError:
      case PurchasesErrorCode.productNotAvailableForPurchaseError:
      case PurchasesErrorCode.storeProblemError:
        return const BillingException('billing_err_store_unavailable');
      case PurchasesErrorCode.purchaseNotAllowedError:
        return const BillingException('billing_err_not_allowed');
      default:
        return const BillingException('billing_err_generic');
    }
  }

  Future<bool> purchaseLifetimePro() async {
    if (_revenueCatReady) {
      try {
        final offerings = await Purchases.getOfferings();
        final current = offerings.current;
        if (current == null || current.availablePackages.isEmpty) {
          throw const BillingException('billing_err_store_unavailable');
        }
        final targetPkg = _findLifetimePackage(current);
        if (targetPkg == null) {
          throw const BillingException('billing_err_store_unavailable');
        }
        final result = await Purchases.purchase(
          PurchaseParams.package(targetPkg),
        );
        return _applyCustomerInfo(result.customerInfo);
      } on PlatformException catch (e) {
        final code = PurchasesErrorHelper.getErrorCode(e);
        if (code == PurchasesErrorCode.purchaseCancelledError) {
          return false;
        }
        if (code == PurchasesErrorCode.productAlreadyPurchasedError) {
          return restorePurchases();
        }
        debugPrint('[GajiMate][Billing] purchase failed ($code): ${e.message}');
        throw _mapPurchaseError(code);
      }
    }

    if (!AppConfig.allowDemoBilling) {
      throw const BillingException('billing_err_store_unavailable');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isProKey, true);
    _isPro = true;
    _safeNotify();
    return true;
  }

  Future<bool> restorePurchases() async {
    if (_revenueCatReady) {
      try {
        final info = await Purchases.restorePurchases();
        return _applyCustomerInfo(info);
      } on PlatformException catch (e) {
        final code = PurchasesErrorHelper.getErrorCode(e);
        if (code == PurchasesErrorCode.purchaseCancelledError) {
          return false;
        }
        debugPrint('[GajiMate][Billing] restore failed ($code): ${e.message}');
        throw _mapPurchaseError(code);
      }
    }
    final prefs = await SharedPreferences.getInstance();
    _isPro = prefs.getBool(_isProKey) ?? false;
    _safeNotify();
    return _isPro;
  }
}
