import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okey_defteri/models/game_models.dart';
import 'package:okey_defteri/screens/americano_game_screen.dart';
import 'package:okey_defteri/screens/game_screen.dart';
import 'package:okey_defteri/screens/home_screen.dart';
import 'package:okey_defteri/screens/past_games_screen.dart';
import 'package:okey_defteri/services/ad_service.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/storage_service.dart';
import 'package:okey_defteri/widgets/active_game_card.dart';
import 'package:okey_defteri/widgets/game_share_card.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          const EventChannel('com.llfbandit.app_links/events'),
          MockStreamHandler.inline(onListen: (_, _) {}),
        );
    await initTestApp();
    // Oturum açılmadığından hiçbir istek gönderilmez; adres de yereldir.
    await Supabase.initialize(
      url: 'http://localhost',
      publishableKey: 'test',
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        autoRefreshToken: false,
      ),
    );
  });

  setUp(initTestApp);
  tearDown(() => AdService.interstitialPresenterForTesting = null);

  for (final mode in [GameMode.okey101, GameMode.americano]) {
    testWidgets('geçmişten silinen puan kaydedilir ve masaya yansır ($mode)', (
      tester,
    ) async {
      final type = mode == GameMode.americano
          ? ScoreType.americanoIslek
          : ScoreType.islekAtti;
      final game = makeGame(mode: mode);
      game.team2.player1.scores.add(entry(type));
      await StorageService.saveActiveGame(game);
      await pumpScreen(
        tester,
        mode == GameMode.americano
            ? AmericanoGameScreen(game: game)
            : GameScreen(game: game),
      );
      final score = '${type.defaultPoints}';
      expect(find.text(score), findsWidgets);

      await tester.tap(find.byTooltip(Localization.current.gameHistory));
      await tester.pumpAndSettle();
      await tester.longPress(
        find.textContaining(type.label(Localization.current)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(Localization.current.commonDelete));
      await tester.pumpAndSettle();

      final saved = await StorageService.getActiveGame();
      expect(saved!.team2.player1.scores, isEmpty);
      final list = await StorageService.getSavedGames();
      expect(list.single.team2.player1.scores, isEmpty);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text(score), findsNothing);
    }, variant: noAds);
  }

  testWidgets('yeni oyundan dönünce ana ekranda devam eden oyun görünür', (
    tester,
  ) async {
    await pumpScreen(tester, const HomeScreen(), size: const Size(540, 1800));
    await tester.tap(find.text(Localization.current.homeNewGame));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    for (var i = 0; i < 6; i++) {
      await tester.enterText(fields.at(i), 'Ad $i');
    }
    await tester.tap(find.text(Localization.current.newGameStartGame));
    await tester.pumpAndSettle();
    await tester.tap(find.text('×2').first);
    await tester.pumpAndSettle();
    expect(await StorageService.getActiveGame(), isNotNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ActiveGameCard), findsOneWidget);
  }, variant: noAds);

  for (final mode in [GameMode.okey101, GameMode.americano]) {
    testWidgets('eski bir oyunu bitirmek devam eden oyunu düşürmez ($mode)', (
      tester,
    ) async {
      await StorageService.saveGame(
        makeGame(id: 'eski', mode: mode, createdAt: DateTime(2025)),
      );
      await StorageService.saveActiveGame(makeGame(id: 'yeni'));
      await pumpScreen(tester, const PastGamesScreen());
      await tester.tap(find.text('VS').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(Localization.current.gameEndGame));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Localization.current.commonYes));
      await tester.pumpAndSettle();

      expect((await StorageService.getActiveGame())?.id, 'yeni');
      final games = await StorageService.getSavedGames();
      expect(games.firstWhere((g) => g.id == 'eski').isFinished, isTrue);
    }, variant: noAds);
  }

  testWidgets('devam eden oyunu bitirmek onu ana ekrandan kaldırır', (
    tester,
  ) async {
    await StorageService.saveActiveGame(makeGame());
    await pumpScreen(tester, const HomeScreen(), size: const Size(540, 1800));
    await tester.tap(find.byType(ActiveGameCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Localization.current.gameEndGame));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Localization.current.commonYes));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(ActiveGameCard), findsNothing);
    expect(await StorageService.getActiveGame(), isNull);
    expect((await StorageService.getSavedGames()).single.isFinished, isTrue);
  }, variant: noAds);

  for (final mode in [GameMode.okey101, GameMode.americano]) {
    Widget screenOf(Game game) => mode == GameMode.americano
        ? AmericanoGameScreen(game: game)
        : GameScreen(game: game);

    testWidgets('reklam açılırken çift dokunuş iki tur atlatmaz ($mode)', (
      tester,
    ) async {
      final pending = <VoidCallback>[];
      // Gerçek servis gibi: ilk istekte reklam açılır, hazır reklam
      // kalmadığından ikinci istek hemen tamamlanır.
      AdService.interstitialPresenterForTesting = (done) =>
          pending.isEmpty ? pending.add(done) : done();
      final game = makeGame(mode: mode);
      await pumpScreen(tester, screenOf(game));
      final next = find.text(Localization.current.gameNextRound);
      await tester.tap(next);
      await tester.tap(next);
      pending.single();
      await tester.pumpAndSettle();
      expect(game.currentRound, 2);

      pending.clear();
      await tester.tap(next);
      pending.single();
      await tester.pumpAndSettle();
      expect(game.currentRound, 3);
    }, variant: noAds);

    testWidgets('reklam kapanmadan ekrandan çıkmak hata vermez ($mode)', (
      tester,
    ) async {
      VoidCallback? done;
      AdService.interstitialPresenterForTesting = (d) => done = d;
      await pumpScreen(tester, screenOf(makeGame(mode: mode)));
      await tester.tap(find.text(Localization.current.gameNextRound));
      await tester.pumpWidget(const SizedBox());
      expect(done!, returnsNormally);
    }, variant: noAds);
  }

  testWidgets('paylaşa iki kez dokunmak hata vermez', (tester) async {
    await StorageService.saveGame(makeGame(isFinished: true));
    await pumpScreen(tester, const PastGamesScreen());
    final share = find.byTooltip(Localization.current.commonShare);
    await tester.tap(share);
    await tester.tap(share);
    await tester.pump();
    final errors = <Object>[];
    for (Object? e; (e = tester.takeException()) != null;) {
      errors.add(e!);
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(errors, isEmpty);
  }, variant: noAds);

  testWidgets('paylaşım kartı süren oyunda kazanan ilan etmez', (tester) async {
    Future<void> show(Game game) => pumpScreen(
      tester,
      SingleChildScrollView(child: GameShareCard(game: game)),
      size: const Size(400, 1600),
    );
    final banner = find.text(
      Localization.current.gameShareWinner('Bizimkiler'),
    );
    final game = makeGame();
    game.team1.player1.scores.add(entry(ScoreType.normalBitti));
    await show(game);
    expect(banner, findsNothing);
    await show(game..isFinished = true);
    expect(banner, findsOneWidget);
  });

  testWidgets('berabere biten tekli Americano kartında kazanan yazmaz', (
    tester,
  ) async {
    final game = makeGame(mode: GameMode.americanoSolo, isFinished: true);
    for (final (p, points) in [
      (game.team1.player1, 85),
      (game.team2.player1, 85),
      (game.team1.player2, 90),
      (game.team2.player2, 120),
    ]) {
      p.scores.add(entry(ScoreType.americanoEldeKalan, points: points));
    }
    await pumpScreen(
      tester,
      SingleChildScrollView(child: GameShareCard(game: game)),
      size: const Size(400, 1600),
    );
    expect(
      find.text(Localization.current.gameShareWinner('Ayşe')),
      findsNothing,
    );
    expect(find.text('🥇'), findsNWidgets(2));
    expect(find.text('🥈'), findsNothing);
    expect(find.text('🥉'), findsOneWidget);
  });
}
