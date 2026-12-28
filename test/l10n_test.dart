import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okey_defteri/l10n/l10n.dart';
import 'package:okey_defteri/main.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/settings_service.dart';
import 'package:okey_defteri/widgets/settings_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Eksik çeviri derlemeyi durdurmaz, İngilizce metni gösterir.
  test('bütün dillerde aynı metinler ve aynı yer tutucular var', () {
    Map<String, String> textsOf(String code) => {
      for (final MapEntry(:key, :value)
          in (jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync())
                  as Map<String, dynamic>)
              .entries)
        if (!key.startsWith('@')) key: value as String,
    };
    Set<String?> placeholders(String text) =>
        RegExp(r'\{(\w+)').allMatches(text).map((m) => m[1]).toSet();

    final english = textsOf('en');
    expect(
      Localization.supportedLanguages,
      AppLocalizations.supportedLocales.map((l) => l.languageCode),
    );
    for (final code in Localization.supportedLanguages) {
      final texts = textsOf(code);
      expect(texts.keys.toSet(), english.keys.toSet(), reason: code);
      for (final MapEntry(:key, :value) in texts.entries) {
        expect(value.trim(), isNotEmpty, reason: '$code $key');
        expect(
          placeholders(value),
          placeholders(english[key]!),
          reason: '$code $key',
        );
      }
    }
  });

  test('önceki sürümün kaydettiği dil korunur', () async {
    for (final (saved, expected) in [
      ('tur', 'tr'),
      ('eng', 'en'),
      ('tr', 'tr'),
      ('xx', 'en'),
    ]) {
      SharedPreferences.setMockInitialValues({'app_language': saved});
      await SettingsService.init();
      Localization.init();
      expect(Localization.currentLanguage, expected, reason: saved);
    }
  });

  testWidgets('dil seçilmemişse telefonun dili kullanılır', (tester) async {
    final device = tester.platformDispatcher;
    addTearDown(device.clearLocalesTestValue);
    for (final (phone, saved, expected) in [
      (const [Locale('tr', 'TR')], null, 'tr'),
      (const [Locale('en', 'US')], null, 'en'),
      (const [Locale('de'), Locale('tr')], null, 'tr'),
      (const [Locale('de')], null, 'en'),
      (const [Locale('tr', 'TR')], 'eng', 'en'),
    ]) {
      device.localesTestValue = phone;
      SharedPreferences.setMockInitialValues({'app_language': ?saved});
      await SettingsService.init();
      Localization.init();
      expect(Localization.currentLanguage, expected, reason: '$phone $saved');
    }
  });

  testWidgets('dil değişince ekran ve Flutter yazıları hemen değişir', (
    tester,
  ) async {
    await initTestApp();
    await tester.runAsync(
      () => Supabase.initialize(
        url: 'http://localhost',
        publishableKey: 'test',
        authOptions: const FlutterAuthClientOptions(
          localStorage: EmptyLocalStorage(),
          autoRefreshToken: false,
          detectSessionInUri: false,
        ),
      ),
    );
    tester.view.physicalSize = const Size(540, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const OkeyDefteriApp());
    await tester.pumpAndSettle();
    BuildContext context() => tester.element(find.byType(Scaffold).first);
    expect(MaterialLocalizations.of(context()).backButtonTooltip, 'Geri');

    SettingsSheet.show(context());
    await tester.pumpAndSettle();
    expect(find.text(Localization.current.settingsLanguage), findsOneWidget);
    await tester.tap(find.text('Türkçe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();

    expect(find.byType(SettingsSheet), findsNothing);
    expect(SettingsService.getLanguage(), 'en');
    expect(MaterialLocalizations.of(context()).backButtonTooltip, 'Back');
    final english = lookupAppLocalizations(const Locale('en'));
    final turkish = lookupAppLocalizations(const Locale('tr'));
    expect(find.text(english.homeNewGame), findsWidgets);
    expect(find.text(turkish.homeNewGame), findsNothing);
  }, variant: noAds);
}
