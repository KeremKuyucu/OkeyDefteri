import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okey_defteri/services/ad_service.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/purchase_service.dart';
import 'package:okey_defteri/services/settings_service.dart';
import 'package:okey_defteri/widgets/ad_banner_widget.dart';
import 'package:okey_defteri/widgets/pro_upgrade_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Google Play yerine geçen sahte mağaza
class _FakeStore extends InAppPurchasePlatform {
  final _updates = StreamController<List<PurchaseDetails>>.broadcast();
  final List<PurchaseDetails> completed = [];

  bool available = true;
  bool hasProduct = true;
  bool restoreThrows = false;
  List<PurchaseDetails> owned = [];
  List<PurchaseDetails> buyResult = [];

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _updates.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(
        productDetails: [
          if (hasProduct)
            ProductDetails(
              id: PurchaseService.proProductId,
              title: 'Pro',
              description: '',
              price: '₺79,99',
              rawPrice: 79.99,
              currencyCode: 'TRY',
            ),
        ],
        notFoundIDs: [if (!hasProduct) PurchaseService.proProductId],
      );

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    _updates.add(buyResult);
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      completed.add(purchase);

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    if (restoreThrows) throw Exception('offline');
    _updates.add(owned);
  }
}

PurchaseDetails _purchase(
  PurchaseStatus status, {
  PurchaseStateWrapper state = PurchaseStateWrapper.purchased,
  bool isAcknowledged = false,
  String productId = PurchaseService.proProductId,
}) => GooglePlayPurchaseDetails(
  productID: productId,
  verificationData: PurchaseVerificationData(
    localVerificationData: '',
    serverVerificationData: 'token',
    source: 'google_play',
  ),
  transactionDate: '0',
  status: status,
  billingClientPurchase: PurchaseWrapper(
    orderId: 'o',
    packageName: 'p',
    purchaseTime: 0,
    purchaseToken: 'token',
    signature: '',
    products: [productId],
    isAutoRenewing: false,
    originalJson: '',
    isAcknowledged: isAcknowledged,
    purchaseState: state,
  ),
);

PurchaseDetails _statusOnly(PurchaseStatus status) => PurchaseDetails(
  productID: '',
  verificationData: PurchaseVerificationData(
    localVerificationData: '',
    serverVerificationData: '',
    source: 'google_play',
  ),
  transactionDate: null,
  status: status,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeStore store;

  setUpAll(() {
    // Gerçek Android faturalandırma eklentisi kaydolmadan örneği oluştur
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    InAppPurchase.instance;
    debugDefaultTargetPlatformOverride = null;
  });

  Future<void> start([Map<String, Object> prefs = const {}]) async {
    await PurchaseService.resetForTesting();
    SharedPreferences.setMockInitialValues(prefs);
    await PurchaseService.init();
    // Açılıştaki sessiz doğrulamanın bitmesini bekle
    await pumpEventQueue();
  }

  setUp(() {
    InAppPurchasePlatform.instance = store = _FakeStore();
  });

  tearDown(PurchaseService.resetForTesting);

  group('tarama hakları', () {
    test('ücretsiz kullanıcıda eklenir, düşer ve 0 altına inmez', () async {
      await start();
      expect(PurchaseService.canUseTileScanner, isFalse);

      await PurchaseService.grantRewardedScanCredits();
      expect(
        PurchaseService.scanCreditsNotifier.value,
        PurchaseService.creditsPerRewardedAd,
      );
      expect(PurchaseService.canUseTileScanner, isTrue);

      expect(await PurchaseService.consumeScanCredit(), isTrue);
      expect(await PurchaseService.consumeScanCredit(), isFalse);
      expect(PurchaseService.scanCreditsNotifier.value, 0);
      expect(PurchaseService.canUseTileScanner, isFalse);
    });

    test('yeniden başlatınca korunur', () async {
      await start();
      await PurchaseService.grantRewardedScanCredits(3);
      await PurchaseService.consumeScanCredit();
      await PurchaseService.resetForTesting();
      await PurchaseService.init();
      await pumpEventQueue();
      expect(PurchaseService.scanCreditsNotifier.value, 2);
    });

    test('Pro kullanıcıda hak düşmez', () async {
      store.owned = [_purchase(PurchaseStatus.restored)];
      await start({'pro_unlocked': true, 'tile_scan_credits': 2});
      expect(await PurchaseService.consumeScanCredit(), isTrue);
      expect(PurchaseService.scanCreditsNotifier.value, 2);
    });

    test('hakkı olmayan Pro kullanıcı tarayıcıyı kullanabilir', () async {
      store.available = false;
      await start({'pro_unlocked': true});
      expect(PurchaseService.canUseTileScanner, isTrue);
      expect(await PurchaseService.consumeScanCredit(), isTrue);
    });
  });

  group('Pro kalıcılığı', () {
    test('çevrimdışıyken önbellekteki Pro korunur', () async {
      store.available = false;
      await start({'pro_unlocked': true});
      expect(PurchaseService.isProNotifier.value, isTrue);
    });

    test('mağaza sorgusu hata verirse Pro korunur', () async {
      store.restoreThrows = true;
      await start({'pro_unlocked': true});
      expect(await PurchaseService.restorePurchases(), ProRestoreResult.error);
      expect(PurchaseService.isProNotifier.value, isTrue);
    });

    test('mağaza sahipliği doğrulamazsa (iade) Pro kaldırılır', () async {
      await start({'pro_unlocked': true});
      expect(PurchaseService.isProNotifier.value, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('pro_unlocked'), isFalse);
    });

    test('açılışta sessizce geri yüklenir ve onaylanır', () async {
      store.owned = [_purchase(PurchaseStatus.restored)];
      await start();
      expect(PurchaseService.isProNotifier.value, isTrue);
      expect(store.completed, hasLength(1));
    });
  });

  group('satın alma', () {
    test(
      'başarılı satın alım Pro açar, kaydeder ve acknowledge eder',
      () async {
        await start();
        store.buyResult = [_purchase(PurchaseStatus.purchased)];
        expect(await PurchaseService.buyPro(), ProPurchaseResult.purchased);
        expect(PurchaseService.isProNotifier.value, isTrue);
        expect(store.completed, hasLength(1));
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('pro_unlocked'), isTrue);
      },
    );

    test('onaylanmış satın alım tekrar acknowledge edilmez', () async {
      await start();
      store.buyResult = [
        _purchase(PurchaseStatus.purchased, isAcknowledged: true),
      ];
      await PurchaseService.buyPro();
      expect(store.completed, isEmpty);
    });

    test('ödemesi bekleyen satın alım Pro açmaz', () async {
      await start();
      store.buyResult = [
        _purchase(PurchaseStatus.pending, state: PurchaseStateWrapper.pending),
      ];
      expect(await PurchaseService.buyPro(), ProPurchaseResult.pending);
      expect(PurchaseService.isProNotifier.value, isFalse);
      expect(store.completed, isEmpty);
    });

    test('"restored" işaretli bekleyen ödeme de Pro açmaz', () async {
      await start();
      store.owned = [
        _purchase(PurchaseStatus.restored, state: PurchaseStateWrapper.pending),
      ];
      expect(
        await PurchaseService.restorePurchases(),
        ProRestoreResult.pending,
      );
      expect(PurchaseService.isProNotifier.value, isFalse);
      expect(store.completed, isEmpty);
    });

    test('iptal ve hata Pro açmaz', () async {
      await start();
      store.buyResult = [_statusOnly(PurchaseStatus.canceled)];
      expect(await PurchaseService.buyPro(), ProPurchaseResult.canceled);
      store.buyResult = [_statusOnly(PurchaseStatus.error)];
      expect(await PurchaseService.buyPro(), ProPurchaseResult.error);
      expect(PurchaseService.isProNotifier.value, isFalse);
    });

    test('"zaten sahipsiniz" hatası Pro yetkisini geri getirir', () async {
      await start();
      store.owned = [_purchase(PurchaseStatus.restored)];
      store.buyResult = [_statusOnly(PurchaseStatus.error)];
      expect(await PurchaseService.buyPro(), ProPurchaseResult.purchased);
      expect(PurchaseService.isProNotifier.value, isTrue);
    });

    test('başka ürün Pro açmaz', () async {
      store.owned = [_purchase(PurchaseStatus.restored, productId: 'baska')];
      await start();
      expect(
        await PurchaseService.restorePurchases(),
        ProRestoreResult.notFound,
      );
      expect(PurchaseService.isProNotifier.value, isFalse);
    });

    test('eksik ürün, bağlantı sorunundan ayrı bildirilir', () async {
      store.hasProduct = false;
      await start();
      expect(await PurchaseService.buyPro(), ProPurchaseResult.productNotFound);

      store.available = false;
      expect(await PurchaseService.buyPro(), ProPurchaseResult.unavailable);
    });

    test('desteklenmeyen platformda güvenli no-op', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await start();
        expect(await PurchaseService.buyPro(), ProPurchaseResult.unavailable);
        expect(
          await PurchaseService.restorePurchases(),
          ProRestoreResult.unavailable,
        );
        expect(PurchaseService.isProNotifier.value, isFalse);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  group('reklamlar', () {
    test('Pro kullanıcıda geçiş reklamı beklemeden devam eder', () async {
      store.available = false;
      await start({'pro_unlocked': true});
      var dismissed = 0;
      AdService.showInterstitialAd(onDismissed: () => dismissed++);
      expect(dismissed, 1);
      expect(
        AdService.createBannerAd(onAdLoaded: () {}, onAdFailedToLoad: (_) {}),
        isNull,
      );
    });

    test('gösterilemeyen ödüllü reklam hak vermez', () async {
      await start();
      var earned = false;
      String? reason;
      await AdService.showRewardedAd(
        onRewardEarned: () => earned = true,
        onFailed: (r) => reason = r,
      );
      expect(earned, isFalse);
      expect(reason, isNotNull);
    });

    testWidgets('Pro alınınca banner boşluğu anında kaybolur', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Center(child: AdBannerWidget())),
      );
      tester.takeException(); // testte reklam eklentisi yok
      expect(tester.getSize(find.byType(AdBannerWidget)).height, 50);

      PurchaseService.isProNotifier.value = true;
      await tester.pump();
      expect(tester.getSize(find.byType(AdBannerWidget)), Size.zero);
    });
  });

  group('ProUpgradeSheet', () {
    setUp(() async {
      await start({'app_language': 'tur'});
      await SettingsService.init();
      await Localization.init();
    });

    Future<List<bool>> open(WidgetTester tester, {required bool gated}) async {
      final results = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await ProUpgradeSheet.show(context, showRewardedOption: gated),
              ),
              child: const Text('aç'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('aç'));
      await tester.pumpAndSettle();
      return results;
    }

    final watchAd = find.byIcon(Icons.play_circle_outline_rounded);

    testWidgets('reklam seçeneği yalnızca kapıdan açılınca görünür', (
      tester,
    ) async {
      await open(tester, gated: false);
      expect(watchAd, findsNothing);
      expect(
        find.text(Localization.t('pro.buy_with_price', args: ['₺79,99'])),
        findsOneWidget,
      );
    });

    testWidgets('reklam yoksa hata gösterir ve sheet açık kalır', (
      tester,
    ) async {
      final results = await open(tester, gated: true);
      await tester.ensureVisible(watchAd);
      await tester.tap(watchAd);
      await tester.pumpAndSettle();
      expect(
        find.text(Localization.t('pro.reward_unavailable')),
        findsOneWidget,
      );
      expect(results, isEmpty);
      expect(PurchaseService.scanCreditsNotifier.value, 0);
    });

    testWidgets('Pro etkinse satın alma yerine rozet gösterir', (tester) async {
      PurchaseService.isProNotifier.value = true;
      await open(tester, gated: false);
      expect(find.byType(ProActiveBadge), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    });
  });

  test('Pro metinleri her iki dilde de eksiksiz', () {
    Set<String> keys(String lang) {
      final json = jsonDecode(
        File('assets/lang/$lang.json').readAsStringSync(),
      );
      return (json['pro'] as Map<String, dynamic>).keys.toSet();
    }

    expect(keys('tur'), keys('eng'));
  });
}
