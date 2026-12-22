import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okey_defteri/models/game_models.dart';
import 'package:okey_defteri/screens/game_screen.dart';
import 'package:okey_defteri/screens/new_game_screen.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/settings_service.dart';
import 'package:okey_defteri/services/storage_service.dart';
import 'package:okey_defteri/widgets/katlamali_threshold_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reklam eklentisi testte bulunmadığından ekranlar Android dışı platformda açılır.
final _noAds = TargetPlatformVariant.only(TargetPlatform.windows);

Game _game({
  bool isKatlamali = true,
  int threshold = 101,
  GameMode mode = GameMode.okey101,
  int currentRound = 1,
  bool isFinished = false,
}) {
  Player player(int seat) =>
      Player(id: 'p$seat', name: 'Oyuncu $seat', seatIndex: seat);
  return Game(
    id: 'g1',
    createdAt: DateTime(2026),
    gameMode: mode,
    currentRound: currentRound,
    isFinished: isFinished,
    rules: GameRules(
      isKatlamali: isKatlamali,
      currentKatlamaliThreshold: threshold,
    ),
    team1: Team(id: 't1', name: 'A', player1: player(0), player2: player(2)),
    team2: Team(id: 't2', name: 'B', player1: player(1), player2: player(3)),
  );
}

/// Test fontu kare glifli olduğundan gerçek fonttan çok daha geniştir; oyuncu
/// kartları sığsın diye ekran testleri varsayılan olarak geniş yüzeyde koşar.
Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(540, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: screen));
  await tester.pumpAndSettle();
}

Finder _button(String key) => find.ancestor(
  of: find.byTooltip(Localization.t(key)),
  matching: find.byType(IconButton),
);

bool _enabled(WidgetTester tester, String key) =>
    tester.widget<IconButton>(_button(key)).onPressed != null;

int _shownThreshold(WidgetTester tester) => tester
    .widget<KatlamaliThresholdBar>(find.byType(KatlamaliThresholdBar))
    .threshold;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'sound_enabled': false,
      'vibration_enabled': false,
      'app_language': 'tur',
    });
    await SettingsService.init();
    await Localization.init();
  });

  group('GameRules', () {
    test('katlamalı alanlar JSON üzerinden korunur', () {
      final restored = GameRules.fromJson(
        jsonDecode(
          jsonEncode(
            GameRules(
              isKatlamali: true,
              currentKatlamaliThreshold: 118,
            ).toJson(),
          ),
        ),
      );
      expect(restored.isKatlamali, isTrue);
      expect(restored.currentKatlamaliThreshold, 118);
    });

    test('eski kayıtlarda alan yoksa mod kapalı, baraj 101', () {
      for (final rules in [GameRules.fromJson(null), GameRules.fromJson({})]) {
        expect(rules.isKatlamali, isFalse);
        expect(rules.currentKatlamaliThreshold, 101);
      }
    });

    test('Game JSON kuralları taşır', () {
      final restored = Game.fromJson(
        jsonDecode(jsonEncode(_game(threshold: 107).toJson())),
      );
      expect(restored.rules.isKatlamali, isTrue);
      expect(restored.rules.currentKatlamaliThreshold, 107);
    });
  });

  group('Game baraj metodları', () {
    test('updateKatlamaliThreshold yalnızca yükseltir', () {
      final game = _game();
      game.updateKatlamaliThreshold(105);
      expect(game.rules.currentKatlamaliThreshold, 105);
      game.updateKatlamaliThreshold(103);
      expect(game.rules.currentKatlamaliThreshold, 105);
    });

    test('setKatlamaliThreshold düşürebilir ama 101 altına inmez', () {
      final game = _game(threshold: 110);
      game.setKatlamaliThreshold(109);
      expect(game.rules.currentKatlamaliThreshold, 109);
      game.setKatlamaliThreshold(40);
      expect(game.rules.currentKatlamaliThreshold, 101);
    });

    test('resetKatlamaliThreshold 101 yapar', () {
      final game = _game(threshold: 140)..resetKatlamaliThreshold();
      expect(game.rules.currentKatlamaliThreshold, 101);
    });
  });

  test('her iki dilde de aynı çeviri anahtarları var', () async {
    Future<Set<String>> keysOf(String lang) async {
      await Localization.changeLanguage(lang);
      return {
        for (final k in [
          'mode_title', 'mode_desc', 'threshold_label', 'increase', //
          'decrease', 'reset', 'enter_opened', 'dialog_title', 'dialog_desc',
          'opened_points', 'error_required', 'error_too_low',
        ])
          if (Localization.t('katlamali.$k') != 'katlamali.$k') k,
      };
    }

    expect((await keysOf('tur')).length, 12);
    expect((await keysOf('eng')).length, 12);
  });

  group('NewGameScreen', () {
    Future<Game> startGame(WidgetTester tester) async {
      final fields = find.byType(TextField);
      for (var i = 0; i < tester.widgetList(fields).length; i++) {
        await tester.ensureVisible(fields.at(i));
        await tester.enterText(fields.at(i), 'Ad $i');
      }
      final start = find.text(Localization.t('new_game.start_game'));
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pumpAndSettle();
      return tester.widget<GameScreen>(find.byType(GameScreen)).game;
    }

    testWidgets('seçenek yalnızca 101 modunda görünür ve oyuna aktarılır', (
      tester,
    ) async {
      await _pump(tester, const NewGameScreen());
      final toggle = find.byType(SwitchListTile);
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);

      await tester.tap(find.text(Localization.t('americano.mode_name')));
      await tester.pumpAndSettle();
      expect(toggle, findsNothing);

      await tester.tap(find.text(Localization.t('americano.mode_101')));
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      final game = await startGame(tester);
      expect(game.rules.isKatlamali, isTrue);
      expect(find.byType(KatlamaliThresholdBar), findsOneWidget);
    }, variant: _noAds);

    testWidgets('açık bırakılıp klasik okeye geçilirse mod kapalı kalır', (
      tester,
    ) async {
      await _pump(tester, const NewGameScreen());
      await tester.tap(find.byType(SwitchListTile));
      await tester.tap(find.text(Localization.t('normal_okey.mode_name')));
      await tester.pumpAndSettle();

      final game = await startGame(tester);
      expect(game.gameMode, GameMode.normalOkey);
      expect(game.rules.isKatlamali, isFalse);
      expect(find.byType(KatlamaliThresholdBar), findsNothing);
    }, variant: _noAds);
  });

  testWidgets('şerit 320px genişlikte taşmaz ve kompakt kalır', (tester) async {
    await _pump(
      tester,
      Scaffold(
        body: Column(
          children: [
            KatlamaliThresholdBar(
              threshold: 188,
              onIncrement: () {},
              onDecrement: () {},
              onReset: () {},
              onEnterOpenedHand: () {},
            ),
          ],
        ),
      ),
      size: const Size(320, 480),
    );
    expect(tester.takeException(), isNull);
    final height = tester.getSize(find.byType(KatlamaliThresholdBar)).height;
    expect(height, lessThanOrEqualTo(60));
  });

  group('GameScreen', () {
    testWidgets('şerit yalnızca katlamalı oyunda görünür', (tester) async {
      await _pump(tester, GameScreen(game: _game(isKatlamali: false)));
      expect(find.byType(KatlamaliThresholdBar), findsNothing);
    }, variant: _noAds);

    testWidgets('+1, -1 ve sıfırla barajı değiştirip kaydeder', (tester) async {
      await _pump(tester, GameScreen(game: _game()));
      expect(_enabled(tester, 'katlamali.reset'), isFalse);
      expect(_enabled(tester, 'katlamali.decrease'), isFalse);

      await tester.tap(_button('katlamali.increase'));
      await tester.pumpAndSettle();
      await tester.tap(_button('katlamali.increase'));
      await tester.pumpAndSettle();
      await tester.tap(_button('katlamali.decrease'));
      await tester.pumpAndSettle();
      expect(_shownThreshold(tester), 102);
      final saved = await StorageService.getActiveGame();
      expect(saved!.rules.currentKatlamaliThreshold, 102);

      await tester.tap(_button('katlamali.reset'));
      await tester.pumpAndSettle();
      expect(_shownThreshold(tester), 101);
    }, variant: _noAds);

    testWidgets('açılan el 104 girilince baraj 105 olur, düşük değer reddedilir', (
      tester,
    ) async {
      await _pump(tester, GameScreen(game: _game()));
      Future<void> enter(String value) async {
        await tester.enterText(find.byType(TextField), value);
        await tester.tap(find.text(Localization.t('common.save')));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('101'));
      await tester.pumpAndSettle();
      await enter('104');
      expect(_shownThreshold(tester), 105);

      await tester.tap(find.text('105'));
      await tester.pumpAndSettle();
      await enter('104');
      expect(
        find.text(Localization.t('katlamali.error_too_low', args: [105])),
        findsOneWidget,
      );
      expect(_shownThreshold(tester), 105);

      await enter('105');
      expect(find.byType(AlertDialog), findsNothing);
      expect(_shownThreshold(tester), 106);
    }, variant: _noAds);

    testWidgets('sonraki tur barajı sıfırlar', (tester) async {
      final game = _game(threshold: 120);
      await _pump(tester, GameScreen(game: game));
      await tester.tap(find.text(Localization.t('game.next_round')));
      await tester.pumpAndSettle();
      expect(game.currentRound, 2);
      expect(_shownThreshold(tester), 101);
    }, variant: _noAds);

    testWidgets('turu geri almak barajı sıfırlar', (tester) async {
      final game = _game(threshold: 120, currentRound: 2);
      await _pump(tester, GameScreen(game: game));
      await tester.longPress(find.text(Localization.t('game.next_round')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Localization.t('game.prev_round_undo')));
      await tester.pumpAndSettle();
      expect(game.currentRound, 1);
      expect(_shownThreshold(tester), 101);
    }, variant: _noAds);

    testWidgets('biten oyunda baraj salt okunur', (tester) async {
      await _pump(
        tester,
        GameScreen(game: _game(threshold: 120, isFinished: true)),
      );
      expect(_shownThreshold(tester), 120);
      for (final key in ['increase', 'decrease', 'reset']) {
        expect(_enabled(tester, 'katlamali.$key'), isFalse);
      }
      await tester.tap(find.text('120'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    }, variant: _noAds);
  });
}
