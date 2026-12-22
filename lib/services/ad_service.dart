import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'purchase_service.dart';

/// Tüm reklam işlemlerini merkezi olarak yöneten servis.
/// Sadece Android platformunda çalışacak şekilde yapılandırılmıştır.
class AdService {
  AdService._();

  // AdMob Reklam Birimi Kimlikleri (Yalnızca Android - Üretim)
  static const String _prodBannerAdUnitId =
      'ca-app-pub-4674396016131447/7054889708';
  static const String _prodInterstitialAdUnitId =
      'ca-app-pub-4674396016131447/8600025809';
  static const String _prodRewardedAdUnitId =
      'ca-app-pub-4674396016131447/REPLACE_WITH_REWARDED_AD_UNIT_ID'; // TODO(admob): AdMob panelinden Rewarded Ad Unit ID ekle

  // Google Android örnek test kimlikleri (debug ve profile derlemeleri için)
  static const String _testBannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewardedAdUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  static const String bannerAdUnitId = kReleaseMode
      ? _prodBannerAdUnitId
      : _testBannerAdUnitId;
  static const String interstitialAdUnitId = kReleaseMode
      ? _prodInterstitialAdUnitId
      : _testInterstitialAdUnitId;
  static const String rewardedAdUnitId = kReleaseMode
      ? _prodRewardedAdUnitId
      : _testRewardedAdUnitId;

  /// Reklamların sadece Android platformunda çalışmasını sağlar
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Pro kullanıcıda hiçbir reklam yüklenmez veya gösterilmez
  static bool get isAdsDisabled => PurchaseService.isProNotifier.value;

  /// MobileAds.instance.initialize() başarıyla tamamlandığında true olur
  static final ValueNotifier<bool> isInitializedNotifier = ValueNotifier<bool>(
    false,
  );

  /// Gizlilik tercihleri girişi yalnızca UMP bunu zorunlu kıldığında (örn. AEA/UK) true olur
  static final ValueNotifier<bool> privacyOptionsRequired =
      ValueNotifier<bool>(false);

  static Future<void> _refreshPrivacyOptionsStatus() async {
    try {
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      privacyOptionsRequired.value =
          status == PrivacyOptionsRequirementStatus.required;
    } catch (e) {
      debugPrint('AdService: privacy options durumu alınamadı: $e');
    }
  }

  static InterstitialAd? _interstitialAd;
  static bool _isLoadingInterstitial = false;
  static RewardedAd? _rewardedAd;
  static Completer<void>? _rewardedLoad;
  static bool _isMobileAdsInitialized = false;
  static bool _isListeningToPro = false;
  static Future<void>? _initFuture;

  /// Reklam servisini, yaş kısıtlama sinyalini ve UMP rıza akışını başlatır
  static Future<void> init() async {
    if (!isSupported) return;
    if (!_isListeningToPro) {
      _isListeningToPro = true;
      PurchaseService.isProNotifier.addListener(_onProChanged);
    }
    // Reklam görmeyecek kullanıcıya rıza formu da gösterilmez
    if (isAdsDisabled) return;
    try {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          ageRestrictedTreatment: AgeRestrictedTreatment.unspecified,
        ),
      );

      // Google UMP (User Messaging Platform) rıza formu ve izin akışı
      final params = ConsentRequestParameters();
      ConsentInformation.instance.requestConsentInfoUpdate(
        params,
        () async {
          ConsentForm.loadAndShowConsentFormIfRequired((
            FormError? loadAndShowError,
          ) async {
            if (loadAndShowError != null) {
              debugPrint(
                'AdService: Rıza formu hatası: ${loadAndShowError.message}',
              );
            }
            await _refreshPrivacyOptionsStatus();
            await _initializeIfAllowed();
          });
        },
        (FormError error) async {
          debugPrint(
            'AdService: Rıza bilgi güncelleme hatası: ${error.message}',
          );
          await _initializeIfAllowed();
        },
      );

      // Önceki oturumdan rıza verilmişse veya rıza gerekmiyorsa doğrudan başlat
      await _initializeIfAllowed();
    } catch (e) {
      debugPrint('AdService: init hatası: $e');
      await _initializeIfAllowed();
    }
  }

  static void _onProChanged() {
    if (isAdsDisabled) {
      dispose();
    } else if (_isMobileAdsInitialized) {
      loadInterstitialAd();
    } else {
      unawaited(init());
    }
  }

  static Future<void> _initializeIfAllowed() async {
    try {
      if (await ConsentInformation.instance.canRequestAds()) {
        await _initializeMobileAds();
      }
    } catch (e) {
      debugPrint('AdService: canRequestAds hatası: $e');
    }
  }

  static Future<void> _initializeMobileAds() {
    if (_isMobileAdsInitialized) return Future.value();

    return _initFuture ??= () async {
      try {
        await MobileAds.instance.initialize();
        _isMobileAdsInitialized = true;
        isInitializedNotifier.value = true;
        loadInterstitialAd();
      } catch (e) {
        debugPrint('AdService: MobileAds initialize hatası: $e');
        _initFuture = null;
      }
    }();
  }

  /// Kullanıcının hedeflenmiş reklam ve gizlilik tercihlerini açar
  static void showPrivacyOptionsForm(
    BuildContext context, {
    String? errorMessage,
  }) {
    if (!isSupported) return;
    try {
      ConsentForm.showPrivacyOptionsForm((FormError? formError) {
        if (formError != null) {
          debugPrint('AdService: Gizlilik formu hatası: ${formError.message}');
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(errorMessage ?? formError.message),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } else {
          debugPrint('AdService: Gizlilik tercihleri güncellendi.');
        }
      });
    } catch (e) {
      debugPrint('AdService: showPrivacyOptionsForm hatası: $e');
    }
  }

  /// Geçiş reklamını arka planda önceden yükler
  static void loadInterstitialAd() {
    if (!isSupported ||
        isAdsDisabled ||
        !_isMobileAdsInitialized ||
        _isLoadingInterstitial ||
        _interstitialAd != null) {
      return;
    }

    _isLoadingInterstitial = true;
    try {
      InterstitialAd.load(
        adUnitId: interstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            debugPrint('AdService: InterstitialAd loaded.');
            _isLoadingInterstitial = false;
            // Yükleme sürerken Pro alınmış olabilir
            if (isAdsDisabled) {
              ad.dispose();
              return;
            }
            _interstitialAd = ad;
          },
          onAdFailedToLoad: (LoadAdError error) {
            debugPrint('AdService: InterstitialAd failed to load: $error');
            _interstitialAd = null;
            _isLoadingInterstitial = false;
          },
        ),
      );
    } catch (e) {
      debugPrint('AdService: InterstitialAd load hatası: $e');
      _isLoadingInterstitial = false;
    }
  }

  /// Geçiş reklamını gösterir.
  /// Reklam kapatıldığında, gösterilemediğinde veya desteklenmediğinde [onDismissed] tetiklenir.
  static void showInterstitialAd({required VoidCallback onDismissed}) {
    if (!isSupported || isAdsDisabled || _interstitialAd == null) {
      onDismissed();
      loadInterstitialAd();
      return;
    }

    final ad = _interstitialAd!;
    _interstitialAd = null;
    unawaited(_presentInterstitial(ad, onDismissed));
  }

  static Future<void> _presentInterstitial(
    InterstitialAd ad,
    VoidCallback onDismissed,
  ) async {
    var isCompleted = false;
    void finish() {
      if (isCompleted) return;
      isCompleted = true;
      ad.dispose();
      try {
        onDismissed();
      } finally {
        loadInterstitialAd();
      }
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('AdService: InterstitialAd failed to show: $error');
        finish();
      },
    );

    try {
      await ad.show();
    } catch (e) {
      debugPrint('AdService: InterstitialAd show hatası: $e');
      finish();
    }
  }

  /// Ödüllü reklamı arka planda önceden yükler
  static void loadRewardedAd() {
    if (!isSupported ||
        isAdsDisabled ||
        !_isMobileAdsInitialized ||
        _rewardedLoad != null ||
        _rewardedAd != null) {
      return;
    }

    final load = _rewardedLoad = Completer<void>();
    void finish() {
      if (identical(_rewardedLoad, load)) _rewardedLoad = null;
      if (!load.isCompleted) load.complete();
    }

    try {
      RewardedAd.load(
        adUnitId: rewardedAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            if (isAdsDisabled) {
              ad.dispose();
            } else {
              _rewardedAd = ad;
            }
            finish();
          },
          onAdFailedToLoad: (error) {
            debugPrint('AdService: RewardedAd failed to load: $error');
            finish();
          },
        ),
      );
    } catch (e) {
      debugPrint('AdService: RewardedAd load hatası: $e');
      finish();
    }
  }

  /// Ödüllü reklamı gösterir; hazır değilse kısa süre yüklenmesini bekler.
  ///
  /// [onRewardEarned] yalnızca reklam ödülü hak ettiğinde çağrılır.
  /// [onDismissed] gösterilen reklam kapandığında (ödül kazanılmasa da),
  /// [onFailed] ise reklam hiç gösterilemediğinde çağrılır.
  /// [isStillWanted] bekleme sırasında ekrandan çıkan kullanıcıya reklam açılmasını önler.
  static Future<void> showRewardedAd({
    required VoidCallback onRewardEarned,
    VoidCallback? onDismissed,
    void Function(String reason)? onFailed,
    bool Function()? isStillWanted,
  }) async {
    if (!isSupported || isAdsDisabled || !_isMobileAdsInitialized) {
      onFailed?.call('unavailable');
      return;
    }

    if (_rewardedAd == null) {
      loadRewardedAd();
      await _rewardedLoad?.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () {},
      );
    }
    if (isStillWanted != null && !isStillWanted()) return;

    final ad = _rewardedAd;
    _rewardedAd = null;
    if (ad == null) {
      onFailed?.call('load_failed');
      return;
    }

    var isClosed = false;
    void close(VoidCallback? callback) {
      if (isClosed) return;
      isClosed = true;
      ad.dispose();
      callback?.call();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => close(onDismissed),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('AdService: RewardedAd failed to show: $error');
        close(() => onFailed?.call('show_failed'));
      },
    );

    try {
      await ad.show(onUserEarnedReward: (_, _) => onRewardEarned());
    } catch (e) {
      debugPrint('AdService: RewardedAd show hatası: $e');
      close(() => onFailed?.call('show_failed'));
    }
  }

  /// Banner reklam nesnesi oluşturur
  static BannerAd? createBannerAd({
    required VoidCallback onAdLoaded,
    required void Function(LoadAdError) onAdFailedToLoad,
  }) {
    if (!isSupported || isAdsDisabled) return null;

    try {
      return BannerAd(
        adUnitId: bannerAdUnitId,
        request: const AdRequest(),
        size: AdSize.banner,
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            debugPrint('AdService: BannerAd loaded.');
            onAdLoaded();
          },
          onAdFailedToLoad: (ad, err) {
            debugPrint('AdService: BannerAd failed to load: $err');
            ad.dispose();
            onAdFailedToLoad(err);
          },
        ),
      );
    } catch (e) {
      debugPrint('AdService: BannerAd create hatası: $e');
      return null;
    }
  }

  /// Bellekteki geçiş ve ödüllü reklamları serbest bırakır
  static void dispose() {
    _interstitialAd?.dispose();
    _interstitialAd = null;
    _isLoadingInterstitial = false;
    _rewardedAd?.dispose();
    _rewardedAd = null;
  }
}
