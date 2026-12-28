import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:okey_defteri/screens/home_screen.dart';
import 'package:okey_defteri/screens/past_games_screen.dart';
import 'package:okey_defteri/services/auth_service.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/storage_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers.dart';

/// Bütün istekler buradan karşılanır; test ağa hiç çıkmaz.
late http.Response Function(http.Request request) _server;

String _fakeSession() {
  final exp =
      DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch ~/
      1000;
  String part(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return jsonEncode({
    'access_token':
        '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'exp': exp, 'sub': 'u1'})}.${part('x')}',
    'expires_in': 86400,
    'refresh_token': 'r',
    'token_type': 'bearer',
    'user': {
      'id': 'u1',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'aud': 'authenticated',
      'created_at': '2026-01-01T00:00:00Z',
    },
  });
}

http.Response _json(http.Request request, Object body, [int status = 200]) =>
    http.Response(
      jsonEncode(body),
      status,
      request: request,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          const EventChannel('com.llfbandit.app_links/events'),
          MockStreamHandler.inline(onListen: (_, _) {}),
        );
    await initTestApp();
    _server = (r) => _json(r, []);
    await Supabase.initialize(
      url: 'http://localhost',
      publishableKey: 'test',
      httpClient: MockClient((r) async => _server(r)),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        autoRefreshToken: false,
      ),
    );
    await Supabase.instance.client.auth.recoverSession(_fakeSession());
  });

  setUp(() async {
    await initTestApp();
    expect(AuthService.isSignedIn, isTrue);
  });

  http.Response offline(http.Request r) =>
      _json(r, {'message': 'kapalı', 'code': '500'}, 500);

  Future<void> choose(WidgetTester tester, String label) async {
    await pumpScreen(tester, const HomeScreen(), size: const Size(540, 1800));
    await tester.tap(find.byTooltip(Localization.current.cloudTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('yükleme başarısızsa "yüklendi" denmez', (tester) async {
    await StorageService.saveGame(makeGame(id: 'a'));
    await StorageService.saveGame(makeGame(id: 'b'));
    _server = offline;
    await choose(tester, Localization.current.cloudPushAll);
    expect(find.text(Localization.current.cloudPushSuccess('2')), findsNothing);
    expect(find.text(Localization.current.cloudPushFailed), findsOneWidget);
  }, variant: noAds);

  testWidgets('bir kısmı yüklenemezse sayılar doğru yazılır', (tester) async {
    await StorageService.saveGame(makeGame(id: 'a'));
    await StorageService.saveGame(makeGame(id: 'b'));
    _server = (r) => r.body.contains('"id":"a"') ? _json(r, []) : offline(r);
    await choose(tester, Localization.current.cloudPushAll);
    expect(
      find.text(Localization.current.cloudPushPartial('1', '1')),
      findsOneWidget,
    );
  }, variant: noAds);

  testWidgets('buluta ulaşılamazsa "yedek güncel" denmez', (tester) async {
    _server = offline;
    await choose(tester, Localization.current.cloudRestore);
    expect(find.text(Localization.current.cloudUpToDate), findsNothing);
    expect(find.text(Localization.current.cloudRestoreFailed), findsOneWidget);
  }, variant: noAds);

  testWidgets('bozuk bir bulut kaydı diğer oyunları engellemez', (
    tester,
  ) async {
    _server = (r) => _json(r, [
      {
        'data': {'id': 'bozuk'},
      },
      {'data': makeGame(id: 'saglam').toJson()},
    ]);
    await choose(tester, Localization.current.cloudRestore);
    expect((await StorageService.getSavedGames()).map((g) => g.id), ['saglam']);
    expect(
      find.text(Localization.current.cloudRestoreSuccess('1')),
      findsOneWidget,
    );
  }, variant: noAds);

  testWidgets('buluttan silinemeyen oyun için uyarı çıkar', (tester) async {
    await StorageService.saveGame(makeGame());
    _server = offline;
    await pumpScreen(tester, const PastGamesScreen());
    await tester.tap(find.byTooltip(Localization.current.pastGamesDeleteGame));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Localization.current.pastGamesDeleteEverywhere));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(await StorageService.getSavedGames(), isEmpty);
    expect(
      find.text(Localization.current.pastGamesDeleteCloudFailed),
      findsOneWidget,
    );
  }, variant: noAds);
}
