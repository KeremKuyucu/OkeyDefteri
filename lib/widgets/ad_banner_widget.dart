import 'package:material_ui/material_ui.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../services/ad_service.dart';
import '../services/purchase_service.dart';

class AdBannerWidget extends StatefulWidget {
  const AdBannerWidget({super.key});

  @override
  State<AdBannerWidget> createState() => _AdBannerWidgetState();
}

class _AdBannerWidgetState extends State<AdBannerWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadAd();
    PurchaseService.isProNotifier.addListener(_onProChanged);
    AdService.isInitializedNotifier.addListener(_loadAd);
  }

  void _onProChanged() {
    if (!AdService.isAdsDisabled) {
      _loadAd();
      return;
    }
    final ad = _bannerAd;
    setState(() {
      _bannerAd = null;
      _isLoaded = false;
    });
    // AdWidget ağaçtan çıktıktan sonra serbest bırak
    if (ad != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => ad.dispose());
    }
  }

  void _loadAd() {
    if (!AdService.isSupported || _bannerAd != null) return;

    _bannerAd = AdService.createBannerAd(
      onAdLoaded: () {
        if (mounted) {
          setState(() {
            _isLoaded = true;
          });
        }
      },
      onAdFailedToLoad: (err) {
        if (mounted) {
          setState(() {
            _isLoaded = false;
          });
        }
      },
    );
    _bannerAd?.load();
  }

  @override
  void dispose() {
    PurchaseService.isProNotifier.removeListener(_onProChanged);
    AdService.isInitializedNotifier.removeListener(_loadAd);
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!AdService.isSupported) {
      return const SizedBox.shrink();
    }

    return ValueListenableBuilder<bool>(
      valueListenable: PurchaseService.isProNotifier,
      builder: (context, isPro, _) {
        if (isPro) return const SizedBox.shrink();

        if (_bannerAd != null && _isLoaded) {
          return Container(
            width: _bannerAd!.size.width.toDouble(),
            height: _bannerAd!.size.height.toDouble(),
            alignment: Alignment.center,
            child: AdWidget(ad: _bannerAd!),
          );
        }

        // Reklam henüz yüklenmediğinde boşluk koruyucu
        return const SizedBox(height: 50, width: double.infinity);
      },
    );
  }
}
