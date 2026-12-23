import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/settings_service.dart';
import 'package:okey_defteri/widgets/settings_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

void main() {
  for (final (lang, label, path) in [
    ('tur', 'Gizlilik Politikası', 'tr'),
    ('eng', 'Privacy Policy', 'en'),
  ]) {
    testWidgets('ayarlardaki politika bağlantısı $lang sayfasını açar', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final opened = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        (call) async {
          opened.add((call.arguments as Map)['url'] as String);
          return true;
        },
      );
      await tester.runAsync(() async {
        await SettingsService.init();
        await Localization.changeLanguage(lang);
      });
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SettingsSheet())),
      );
      final tile = find.text(label);
      await tester.scrollUntilVisible(
        tile,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pump();
      expect(opened, ['https://kuyucu.dev/auth/$path/privacy']);
    });
  }
}
