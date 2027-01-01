import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:okey_defteri/services/ad_service.dart';
import 'package:okey_defteri/services/settings_service.dart';
import 'package:okey_defteri/services/telemetry_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Hiç yanıt vermeyen ağ: bağlantı açılmaz, dışarıya istek çıkmaz.
class _HangingHttp extends HttpOverrides {
  int requests = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) => _HangingClient(this);
}

class _HangingClient implements HttpClient {
  _HangingClient(this._owner);
  final _HangingHttp _owner;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) {
    _owner.requests++;
    return Completer<HttpClientRequest>().future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ağ yavaşken telemetri uygulamanın açılışını bekletmez', () async {
    SharedPreferences.setMockInitialValues({'app_unique_id': 'test'});
    PackageInfo.setMockInitialValues(
      appName: 'Okey Defteri',
      packageName: 'test',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    await SettingsService.init();
    final network = _HangingHttp();
    await HttpOverrides.runWithHttpOverrides(() async {
      TelemetryService.configure(
        app: 'okey_defteri',
        isEnabled: SettingsService.getTelemetryEnabled,
        client: http.Client(),
      );
      TelemetryService.start();
      unawaited(TelemetryService.appOpened());
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }, network);
    expect(network.requests, 1);
  });

  test('rıza alınıp reklamlar başlamadan banner istenmez', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    AdService.isInitializedNotifier.value = false;
    expect(
      AdService.createBannerAd(onAdLoaded: () {}, onAdFailedToLoad: (_) {}),
      isNull,
    );
    AdService.isInitializedNotifier.value = true;
    addTearDown(() => AdService.isInitializedNotifier.value = false);
    expect(
      AdService.createBannerAd(onAdLoaded: () {}, onAdFailedToLoad: (_) {}),
      isNotNull,
    );
  });
}
