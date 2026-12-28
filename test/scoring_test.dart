import 'package:flutter_test/flutter_test.dart';
import 'package:okey_defteri/models/game_models.dart';
import 'package:okey_defteri/screens/career_screen.dart';
import 'package:okey_defteri/screens/game_screen.dart';
import 'package:okey_defteri/screens/stats_screen.dart';
import 'package:okey_defteri/services/career_service.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/storage_service.dart';
import 'package:okey_defteri/widgets/bulk_round_end_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(initTestApp);

  Player player(List<ScoreEntry> scores) =>
      Player(id: 'p', name: 'Ayşe', seatIndex: 0, scores: scores);

  group('sayaçlar', () {
    test('Americano\'da cezalı bitişler galibiyet sayılmaz', () {
      expect(player([entry(ScoreType.americanoYanlisBitti)]).winCount, 0);
      expect(player([entry(ScoreType.americanoIslekAtarakBitti)]).winCount, 0);
      expect(
        player([
          entry(ScoreType.americanoKazandi),
          entry(ScoreType.americanoOkeyAtarakBitti, round: 2),
        ]).winCount,
        2,
      );
    });

    test('klasik okeyde kazanılan puan ceza sayılmaz', () {
      final winner = player([
        entry(ScoreType.normalOkeyBitti),
        entry(ScoreType.normalOkeyCiftVeOkeyBitti, round: 2),
      ]);
      expect(winner.penaltyCount, 0);
      expect(winner.winCount, 2);
      expect(player([entry(ScoreType.islekAtti)]).penaltyCount, 1);

      final game = makeGame(mode: GameMode.normalOkey, isFinished: true);
      game.team1.player1.scores.add(entry(ScoreType.normalOkeyBitti));
      final profile = CareerService.buildProfilesFromGames([
        game,
      ]).firstWhere((p) => p.name == 'Ayşe');
      expect(profile.totalPenalties, 0);
    });
  });

  group('tek oyuncuya puan girişi', () {
    Future<Game> addFinishThenPenalty(
      WidgetTester tester,
      ScoreType finish, {
      bool isWinnerCiftli = false,
    }) async {
      final game = makeGame();
      game.team1.player1.scores.add(entry(finish, isCiftli: isWinnerCiftli));
      await pumpScreen(
        tester,
        GameScreen(game: game),
        size: const Size(540, 2400),
      );
      await tester.tap(find.text('Can'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.textContaining(ScoreType.acamadi.label(Localization.current)),
      );
      await tester.pumpAndSettle();
      return game;
    }

    // docs/101-okey-kurallari.md, VI. özet tablo
    for (final (finish, isCiftli, expected) in [
      (ScoreType.okeyAtarakBitti, false, 404),
      (ScoreType.eldenBitti, false, 404),
      (ScoreType.okeyAtarakEldenBitti, false, 808),
      (ScoreType.normalBitti, true, 404),
      (ScoreType.okeyAtarakBitti, true, 808),
    ]) {
      testWidgets(
        '${finish.name}${isCiftli ? ' (çiftli)' : ''}: açamayan $expected alır',
        (tester) async {
          final game = await addFinishThenPenalty(
            tester,
            finish,
            isWinnerCiftli: isCiftli,
          );
          expect(game.team2.player1.totalScore, expected);
        },
        variant: noAds,
      );
    }

    testWidgets('normal bitişte ceza katlanmaz', (tester) async {
      final game = await addFinishThenPenalty(tester, ScoreType.normalBitti);
      expect(game.team2.player1.totalScore, 202);
    }, variant: noAds);

    // docs/101-okey-kurallari.md, III.19 ve özet tablo: çiftten bitme -202
    testWidgets('çiftli bitiren, el sonu penceresindeki gibi -202 alır', (
      tester,
    ) async {
      final game = makeGame();
      game.team2.player1.isCiftliGidiyor = true;
      await pumpScreen(
        tester,
        GameScreen(game: game),
        size: const Size(540, 2400),
      );
      await tester.tap(find.text('Can'));
      await tester.pumpAndSettle();
      expect(find.textContaining('-202 puan'), findsWidgets);
      await tester.tap(
        find.textContaining(ScoreType.normalBitti.label(Localization.current)),
      );
      await tester.pumpAndSettle();
      expect(game.team2.player1.totalScore, -202);
    }, variant: noAds);
  });

  group('el sonu penceresi', () {
    /// Ayşe bitirir, Can ve Zeynep'e verilen puanlar yazılır.
    Future<Game> finishRound(
      WidgetTester tester, {
      ScoreType finish = ScoreType.normalBitti,
      bool isWinnerCiftli = false,
      bool isLoserCiftli = false,
      required String loserPoints,
    }) async {
      final game = makeGame();
      game.team1.player1.isCiftliGidiyor = isWinnerCiftli;
      game.team2.player1.isCiftliGidiyor = isLoserCiftli;
      await pumpScreen(
        tester,
        GameScreen(game: game),
        size: const Size(540, 2400),
      );
      final state = find.byType(BulkRoundEndDialog);
      await tester.tap(find.byIcon(Icons.style_rounded).first);
      await tester.pumpAndSettle();
      expect(state, findsOneWidget);
      Finder inSheet(Finder f) => find.descendant(of: state, matching: f);
      await tester.tap(
        inSheet(find.textContaining('${finish.label(Localization.current)} (')),
      );
      await tester.tap(inSheet(find.text('Ayşe')));
      await tester.pumpAndSettle();
      await tester.enterText(
        inSheet(find.byType(TextField)).first,
        loserPoints,
      );
      await tester.enterText(inSheet(find.byType(TextField)).last, '10');
      await tester.pumpAndSettle();
      await tester.tap(inSheet(find.text(Localization.current.commonSave)));
      await tester.pumpAndSettle();
      return game;
    }

    testWidgets('okey atarak elden bitince ceza dörde katlanır', (
      tester,
    ) async {
      final game = await finishRound(
        tester,
        finish: ScoreType.okeyAtarakEldenBitti,
        loserPoints: '50',
      );
      expect(game.team1.player1.totalScore, -404);
      expect(game.team2.player1.totalScore, 200);
      expect(game.team2.player2.totalScore, 40);
    }, variant: noAds);

    testWidgets('çiftten bitince ceza ikiye katlanır', (tester) async {
      final game = await finishRound(
        tester,
        isWinnerCiftli: true,
        loserPoints: '50',
      );
      expect(game.team2.player1.totalScore, 100);
    }, variant: noAds);

    testWidgets('çifte gidip açamayan 202, açan taşının iki katını alır', (
      tester,
    ) async {
      var game = await finishRound(
        tester,
        isLoserCiftli: true,
        loserPoints: '202',
      );
      expect(game.team2.player1.totalScore, 202);
      expect(game.team2.player1.scores.single.type, ScoreType.acamadi);
      await tester.pumpWidget(const SizedBox());
      game = await finishRound(tester, isLoserCiftli: true, loserPoints: '50');
      expect(game.team2.player1.totalScore, 100);
    }, variant: noAds);
  });

  test('eski kayıtlardaki okey bitişi iki kat okunmaya devam eder', () {
    final old = entry(ScoreType.eldeKalanTaslar, points: 50).toJson()
      ..remove('finishMultiplier')
      ..['isOkeyFinish'] = true;
    expect(ScoreEntry.fromJson(old).effectivePoints, 100);
    expect(
      ScoreEntry.fromJson(old..['finishMultiplier'] = 4).effectivePoints,
      200,
    );
  });

  testWidgets('geri alma penceresi hesaba katılan puanı gösterir', (
    tester,
  ) async {
    final game = makeGame();
    game.team2.player1.scores.add(
      entry(ScoreType.eldeKalanTaslar, points: 50, isCiftli: true),
    );
    await pumpScreen(tester, GameScreen(game: game));
    await tester.longPress(find.text('Can'));
    await tester.pumpAndSettle();
    expect(find.text('+100'), findsOneWidget);
    expect(find.text('+50'), findsNothing);
  }, variant: noAds);

  testWidgets('Americano hata analizinde Americano cezaları sayılır', (
    tester,
  ) async {
    final game = makeGame(mode: GameMode.americano);
    game.team1.player1.scores.addAll([
      entry(ScoreType.americanoIslek),
      entry(ScoreType.americanoHile),
    ]);
    await pumpScreen(
      tester,
      StatsScreen(game: game),
      size: const Size(900, 3000),
    );
    // Kırılım kartında "(×1)" ekiyle, hata analizinde yalın yazar
    for (final type in [ScoreType.americanoIslek, ScoreType.americanoHile]) {
      expect(
        find.text('${type.emoji} ${type.label(Localization.current)}'),
        findsOneWidget,
      );
    }
    expect(
      find.text(
        '${ScoreType.acamadi.emoji} ${ScoreType.acamadi.label(Localization.current)}',
      ),
      findsNothing,
    );
  });

  group('karneler', () {
    /// Oyuncu listesindeki kart; rekor ve ikili kartlarında avatar yoktur.
    Finder cardOf(String name) => find.ancestor(
      of: find.byType(CircleAvatar),
      matching: find.ancestor(of: find.text(name), matching: find.byType(Card)),
    );

    Future<void> openWith(WidgetTester tester, List<Game> games) async {
      for (final g in games) {
        await StorageService.saveGame(g);
      }
      await pumpScreen(
        tester,
        const CareerScreen(),
        size: const Size(900, 3000),
      );
    }

    test('yarım kalan oyun maç sayılmaz', () {
      final finished = makeGame(isFinished: true);
      finished.team1.player1.scores.add(entry(ScoreType.normalBitti));
      final unfinished = makeGame(id: 'g2');
      unfinished.team1.player1.scores.add(entry(ScoreType.islekAtti));
      final ayse = CareerService.buildProfilesFromGames([
        finished,
        unfinished,
      ]).firstWhere((p) => p.name == 'Ayşe');
      expect(ayse.gamesPlayed, 1);
      expect(ayse.gamesWon, 1);
      expect(ayse.totalPenalties, 0);
      expect(ayse.totalPoints, -101);
      expect(CareerService.buildProfilesFromGames([unfinished]), isEmpty);
    });

    test('tekli Americano\'da toplam puan eşitse oyun berabere sayılır', () {
      final game = makeGame(mode: GameMode.americanoSolo, isFinished: true);
      final [ayse, mehmet, can, zeynep] = [
        game.team1.player1,
        game.team1.player2,
        game.team2.player1,
        game.team2.player2,
      ];
      ayse.scores.add(entry(ScoreType.americanoEldeKalan, points: 85));
      can.scores.add(entry(ScoreType.americanoEldeKalan, points: 85));
      mehmet.scores.add(entry(ScoreType.americanoEldeKalan, points: 90));
      zeynep.scores.add(entry(ScoreType.americanoEldeKalan, points: 120));
      int wins() => CareerService.buildProfilesFromGames([
        game,
      ]).fold(0, (sum, p) => sum + p.gamesWon);

      expect(game.leadingPlayer, isNull);
      expect(wins(), 0);
      expect([ayse, can, mehmet, zeynep].map(game.rankOf), [0, 0, 2, 3]);

      can.scores.add(entry(ScoreType.americanoIslek));
      expect(game.leadingPlayer, ayse);
      expect(wins(), 1);
    });

    testWidgets('arama Türkçe büyük İ ve I ile de bulur', (tester) async {
      await openWith(tester, [
        makeGame(
          isFinished: true,
          names: ['İbrahim', 'Işık', 'Mehmet', 'Zeynep'],
        ),
      ]);
      await tester.enterText(find.byType(TextField), 'ibrahim');
      await tester.pumpAndSettle();
      expect(cardOf('İbrahim'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'ışık');
      await tester.pumpAndSettle();
      expect(cardOf('Işık'), findsOneWidget);
      expect(cardOf('Mehmet'), findsNothing);
    });

    testWidgets('"En Az Ceza" ceza sayısına göre sıralar', (tester) async {
      // Can'ın puanı düşük ama cezası çok; Ayşe'nin tek cezası var.
      final game = makeGame(isFinished: true);
      game.team2.player1.scores.addAll([
        for (var r = 1; r <= 3; r++) entry(ScoreType.islekAtti, round: r),
        for (var r = 1; r <= 3; r++)
          entry(ScoreType.okeyAtarakBitti, round: r + 3),
      ]);
      game.team1.player1.scores.add(entry(ScoreType.acamadi));
      await openWith(tester, [game]);
      await tester.tap(
        find.text(Localization.current.careerFilterLeastPenalty),
      );
      await tester.pumpAndSettle();
      double top(String name) => tester.getTopLeft(cardOf(name)).dy;
      expect(top('Ayşe'), lessThan(top('Can')));
    });
  });

  testWidgets('emojiyle başlayan adın baş harfi bozulmaz', (tester) async {
    final game = makeGame(names: ['😀 Ali', 'Can', 'Mehmet', 'Zeynep']);
    await pumpScreen(tester, GameScreen(game: game));
    expect(find.text('😀'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: noAds);
}
