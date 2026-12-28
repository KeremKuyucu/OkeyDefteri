import 'package:flutter_test/flutter_test.dart';
import 'package:okey_defteri/models/game_models.dart';
import 'package:okey_defteri/screens/career_screen.dart';
import 'package:okey_defteri/screens/game_screen.dart';
import 'package:okey_defteri/screens/stats_screen.dart';
import 'package:okey_defteri/services/career_service.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/storage_service.dart';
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
      ScoreType finish,
    ) async {
      final game = makeGame();
      game.team1.player1.scores.add(entry(finish));
      await pumpScreen(
        tester,
        GameScreen(game: game),
        size: const Size(540, 2400),
      );
      await tester.tap(find.text('Can'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining(ScoreType.acamadi.label));
      await tester.pumpAndSettle();
      return game;
    }

    testWidgets('okey atarak elden bitince rakibin cezası ikiye katlanır', (
      tester,
    ) async {
      final game = await addFinishThenPenalty(
        tester,
        ScoreType.okeyAtarakEldenBitti,
      );
      expect(game.team2.player1.totalScore, 404);
    }, variant: noAds);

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
      await tester.tap(find.textContaining(ScoreType.normalBitti.label));
      await tester.pumpAndSettle();
      expect(game.team2.player1.totalScore, -202);
    }, variant: noAds);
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
      expect(find.text('${type.emoji} ${type.label}'), findsOneWidget);
    }
    expect(
      find.text('${ScoreType.acamadi.emoji} ${ScoreType.acamadi.label}'),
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
        find.text(Localization.t('career.filter_least_penalty')),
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
