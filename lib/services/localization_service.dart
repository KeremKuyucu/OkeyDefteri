import 'package:flutter/widgets.dart';

import '../l10n/generated/app_localizations.dart';
import 'settings_service.dart';

/// Seçili dili tutar; metinler `lib/l10n/*.arb` dosyalarındadır.
abstract final class Localization {
  static const Map<String, String> languages = {
    'en': 'English',
    'tr': 'Türkçe',
  };

  /// 2.2.2 ve öncesinin kaydettiği kodlar
  static const Map<String, String> _legacyCodes = {'eng': 'en', 'tur': 'tr'};

  static final ValueNotifier<Locale> localeNotifier = ValueNotifier(
    const Locale('en'),
  );

  static List<String> get supportedLanguages => languages.keys.toList();
  static String get currentLanguage => localeNotifier.value.languageCode;

  /// BuildContext bulunmayan yerler için; ekranlarda `context.l10n` kullanılır.
  static AppLocalizations get current =>
      lookupAppLocalizations(localeNotifier.value);

  static String getDisplayName(String code) => languages[code] ?? code;

  static void init() =>
      _apply(SettingsService.getLanguage() ?? _deviceLanguage);

  static Future<void> changeLanguage(String code) async {
    _apply(code);
    await SettingsService.setLanguage(currentLanguage);
  }

  /// Telefonun dil sıralamasında desteklenen ilk dil
  static String get _deviceLanguage => WidgetsBinding
      .instance
      .platformDispatcher
      .locales
      .map((locale) => locale.languageCode)
      .firstWhere(languages.containsKey, orElse: () => 'en');

  static void _apply(String code) {
    final resolved = _legacyCodes[code] ?? code;
    localeNotifier.value = Locale(
      languages.containsKey(resolved) ? resolved : 'en',
    );
  }
}
