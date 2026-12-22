import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'localization_service.dart';

/// [PurchaseService.buyPro] akışının sonucu
enum ProPurchaseResult {
  purchased,
  pending,
  canceled,

  /// Google Play'e ulaşılamadı
  unavailable,

  /// Google Play'e ulaşıldı ama ürün bilgisi alınamadı
  productNotFound,
  error,
}

/// [PurchaseService.restorePurchases] akışının sonucu
enum ProRestoreResult { restored, pending, notFound, unavailable, error }

/// Tek seferlik Pro paketini ve ödüllü reklamla kazanılan tarama haklarını yönetir.
/// Mağaza yalnızca Android'de vardır; diğer platformlarda tüm çağrılar güvenlidir.
class PurchaseService {
  PurchaseService._();

  static const String proProductId =
      'okey_defteri_pro'; // TODO(play-console): Google Play Console tek seferlik ürün ID'si ile eşleştir

  /// Tamamlanan her ödüllü reklam için verilen tarama hakkı
  static const int creditsPerRewardedAd = 1;

  static const String _proKey = 'pro_unlocked';
  static const String _creditsKey = 'tile_scan_credits';
  static const Duration _storeTimeout = Duration(seconds: 12);

  static final ValueNotifier<bool> isProNotifier = ValueNotifier<bool>(false);
  static final ValueNotifier<int> scanCreditsNotifier = ValueNotifier<int>(0);

  /// Mağazadan çekilen ürün; çevrimdışıyken veya ürün bulunamazsa null
  static final ValueNotifier<ProductDetails?> productNotifier =
      ValueNotifier<ProductDetails?>(null);

  static SharedPreferences? _prefs;
  static StreamSubscription<List<PurchaseDetails>>? _subscription;
  static Completer<ProPurchaseResult>? _buyCompleter;
  static Completer<ProRestoreResult>? _restoreCompleter;
  static Future<ProRestoreResult>? _restoreInFlight;

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get canUseTileScanner =>
      isProNotifier.value || scanCreditsNotifier.value > 0;

  /// Mağazanın yerel fiyatı; çekilemediyse fiyatın Play Store'da görüneceği notu
  static String get proPriceLabel =>
      productNotifier.value?.price ?? Localization.t('pro.price_unavailable');

  /// Önbellekteki yetkiyi hemen yükler. Mağaza bağlantısı ve satın alma
  /// doğrulaması uygulama açılışını bekletmemek için arka planda yürür.
  static Future<void> init() async {
    final prefs = _prefs = await SharedPreferences.getInstance();
    isProNotifier.value = prefs.getBool(_proKey) ?? false;
    scanCreditsNotifier.value = prefs.getInt(_creditsKey) ?? 0;

    if (!isSupported) return;
    try {
      _subscription ??= InAppPurchase.instance.purchaseStream.listen(
        _handlePurchaseUpdates,
        onError: (Object e) =>
            debugPrint('PurchaseService: purchaseStream hatası: $e'),
      );
    } catch (e) {
      debugPrint('PurchaseService: init hatası: $e');
      return;
    }
    unawaited(_syncWithStore());
  }

  static Future<void> _syncWithStore() async {
    if (!await _isStoreAvailable()) return;
    await Future.wait([_loadProduct(), restorePurchases()]);
  }

  static Future<bool> _isStoreAvailable() async {
    if (!isSupported) return false;
    try {
      return await InAppPurchase.instance.isAvailable().timeout(_storeTimeout);
    } catch (e) {
      debugPrint('PurchaseService: mağaza kullanılamıyor: $e');
      return false;
    }
  }

  static Future<ProductDetails?> _loadProduct() async {
    try {
      final response = await InAppPurchase.instance
          .queryProductDetails({proProductId})
          .timeout(_storeTimeout);
      for (final product in response.productDetails) {
        if (product.id == proProductId) return productNotifier.value = product;
      }
      debugPrint('PurchaseService: ürün bulunamadı: ${response.notFoundIDs}');
    } catch (e) {
      debugPrint('PurchaseService: ürün sorgu hatası: $e');
    }
    return null;
  }

  /// Satın alma ekranını açar ve mağazadan gelen sonucu bekler.
  static Future<ProPurchaseResult> buyPro() async {
    if (isProNotifier.value) return ProPurchaseResult.purchased;
    if (!await _isStoreAvailable()) return ProPurchaseResult.unavailable;

    final product = productNotifier.value ?? await _loadProduct();
    if (product == null) return ProPurchaseResult.productNotFound;

    _finishBuy(ProPurchaseResult.canceled);
    final completer = _buyCompleter = Completer<ProPurchaseResult>();
    try {
      final started = await InAppPurchase.instance.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!started) await _finishFailedBuy();
    } catch (e) {
      debugPrint('PurchaseService: satın alma başlatılamadı: $e');
      _finishBuy(ProPurchaseResult.error);
    }
    return completer.future;
  }

  static void _finishBuy(ProPurchaseResult result) {
    final completer = _buyCompleter;
    _buyCompleter = null;
    if (completer != null && !completer.isCompleted) completer.complete(result);
  }

  /// "Ürüne zaten sahipsiniz" de hata olarak gelir; mağazaya sorarak ayırt eder.
  static Future<void> _finishFailedBuy() async {
    if (_buyCompleter == null) return;
    final restored = await restorePurchases();
    _finishBuy(
      restored == ProRestoreResult.restored
          ? ProPurchaseResult.purchased
          : ProPurchaseResult.error,
    );
  }

  /// Satın alımları mağazadan sorgular. Mağaza sahip olunmadığını kesin olarak
  /// bildirirse (iade, hesap değişikliği) önbellekteki Pro yetkisi kaldırılır;
  /// bağlantı hatalarında yetkiye dokunulmaz.
  static Future<ProRestoreResult> restorePurchases() {
    return _restoreInFlight ??= _restore().whenComplete(
      () => _restoreInFlight = null,
    );
  }

  static Future<ProRestoreResult> _restore() async {
    if (!await _isStoreAvailable()) return ProRestoreResult.unavailable;
    final completer = _restoreCompleter = Completer<ProRestoreResult>();
    try {
      await InAppPurchase.instance.restorePurchases().timeout(_storeTimeout);
      return await completer.future.timeout(_storeTimeout);
    } catch (e) {
      debugPrint('PurchaseService: geri yükleme hatası: $e');
      return ProRestoreResult.error;
    } finally {
      _restoreCompleter = null;
    }
  }

  static bool _isPendingPayment(PurchaseDetails details) {
    if (details.status == PurchaseStatus.pending) return true;
    // Play eklentisi geri yüklemede ödemesi bekleyen satın alımları da
    // "restored" işaretler; gerçek durum yalnızca ham kayıttadır.
    return details is GooglePlayPurchaseDetails &&
        details.billingClientPurchase.purchaseState !=
            PurchaseStateWrapper.purchased;
  }

  static bool _isOwned(PurchaseDetails details) =>
      (details.status == PurchaseStatus.purchased ||
          details.status == PurchaseStatus.restored) &&
      !_isPendingPayment(details);

  static Future<void> _handlePurchaseUpdates(
    List<PurchaseDetails> updates,
  ) async {
    var isOwned = false;
    var isPending = false;
    for (final details in updates) {
      if (details.productID != proProductId) continue;
      if (_isOwned(details)) {
        isOwned = true;
        await _setPro(true);
        // Onaylanmayan satın alımları Google Play 3 gün sonra iade eder.
        // Burada başarısız olursa bir sonraki açılıştaki geri yükleme tekrar dener.
        if (details.pendingCompletePurchase) await _acknowledge(details);
      } else if (_isPendingPayment(details)) {
        isPending = true;
      }
    }

    // Boş liste yalnızca geri yüklemeden gelir: hesapta hiç satın alım yok.
    final isRestoreBatch = updates.every(
      (d) => d.status == PurchaseStatus.restored,
    );
    if (isRestoreBatch) {
      final completer = _restoreCompleter;
      if (completer == null || completer.isCompleted) return;
      if (!isOwned) await _setPro(false);
      if (completer.isCompleted) return;
      completer.complete(
        isOwned
            ? ProRestoreResult.restored
            : isPending
            ? ProRestoreResult.pending
            : ProRestoreResult.notFound,
      );
      return;
    }

    if (isOwned) {
      _finishBuy(ProPurchaseResult.purchased);
    } else if (isPending) {
      _finishBuy(ProPurchaseResult.pending);
    } else if (updates.any((d) => d.status == PurchaseStatus.canceled)) {
      _finishBuy(ProPurchaseResult.canceled);
    } else {
      await _finishFailedBuy();
    }
  }

  static Future<void> _acknowledge(PurchaseDetails details) async {
    try {
      await InAppPurchase.instance.completePurchase(details);
    } catch (e) {
      debugPrint('PurchaseService: completePurchase hatası: $e');
    }
  }

  static Future<void> _setPro(bool value) async {
    if (isProNotifier.value == value) return;
    isProNotifier.value = value;
    await _prefs?.setBool(_proKey, value);
  }

  /// Ödüllü reklam sonuna kadar izlendiğinde tarama hakkı ekler.
  static Future<void> grantRewardedScanCredits([
    int count = creditsPerRewardedAd,
  ]) async {
    if (count <= 0) return;
    scanCreditsNotifier.value += count;
    await _prefs?.setInt(_creditsKey, scanCreditsNotifier.value);
  }

  /// Bir tarama hakkı kullanır. Pro kullanıcıda hak düşmez.
  /// Kullanılacak hak yoksa false döner.
  static Future<bool> consumeScanCredit() async {
    if (isProNotifier.value) return true;
    if (scanCreditsNotifier.value <= 0) return false;
    scanCreditsNotifier.value--;
    await _prefs?.setInt(_creditsKey, scanCreditsNotifier.value);
    return true;
  }

  /// Statik durumu testler arasında sıfırlar.
  @visibleForTesting
  static Future<void> resetForTesting() async {
    await _subscription?.cancel();
    _subscription = null;
    _buyCompleter = null;
    _restoreCompleter = null;
    _restoreInFlight = null;
    _prefs = null;
    isProNotifier.value = false;
    scanCreditsNotifier.value = 0;
    productNotifier.value = null;
  }
}
