import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okey_defteri/models/game_models.dart';
import 'package:okey_defteri/screens/americano_game_screen.dart';
import 'package:okey_defteri/screens/career_screen.dart';
import 'package:okey_defteri/screens/game_rules_screen.dart';
import 'package:okey_defteri/screens/game_screen.dart';
import 'package:okey_defteri/screens/home_screen.dart';
import 'package:okey_defteri/screens/new_game_screen.dart';
import 'package:okey_defteri/screens/past_games_screen.dart';
import 'package:okey_defteri/screens/score_history_screen.dart';
import 'package:okey_defteri/screens/stats_screen.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/storage_service.dart';
import 'package:okey_defteri/widgets/americano_penalty_dialog.dart';
import 'package:okey_defteri/widgets/americano_score_dialog.dart';
import 'package:okey_defteri/widgets/bulk_round_end_dialog.dart';
import 'package:okey_defteri/widgets/game_share_card.dart';
import 'package:okey_defteri/widgets/normal_okey_round_end_dialog.dart';
import 'package:okey_defteri/widgets/score_input_dialog.dart';
import 'package:okey_defteri/widgets/settings_sheet.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers.dart';

const _names = [
  'Muhammed Abdurrahman Yılmazoğlu',
  'Ayşegül Karaosmanoğlu',
  'Can',
  'Zeynep Nur',
];
const _teams = ['Mahallenin Yenilmez Okeycileri', 'Karşı Kahvenin Ustaları'];

Game _fullGame(GameMode mode, {bool isFinished = false, String id = 'g1'}) {
  final game = makeGame(
    id: id,
    mode: mode,
    names: _names,
    teamNames: _teams,
    currentRound: 12,
    isFinished: isFinished,
  );
  final types = game.isAmericano
      ? [
          ScoreType.americanoIslekAtarakBitti,
          ScoreType.americanoOkeyAtarakBitti,
          ScoreType.americanoTakimYokOkeyAldi,
        ]
      : game.isNormalOkey
      ? [ScoreType.normalOkeyCiftVeOkeyBitti]
      : [
          ScoreType.okeyAtarakEldenBitti,
          ScoreType.acamadi,
          ScoreType.okeyiniAldilar,
        ];
  for (final p in game.allPlayers) {
    p.isCiftliGidiyor = mode == GameMode.okey101;
    for (var round = 1; round <= 12; round++) {
      for (final type in types) {
        p.scores.add(entry(type, round: round));
      }
    }
  }
  return game;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          const EventChannel('com.llfbandit.app_links/events'),
          MockStreamHandler.inline(onListen: (_, _) {}),
        );
    await initTestApp();
    await Supabase.initialize(
      url: 'http://localhost',
      publishableKey: 'test',
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        autoRefreshToken: false,
      ),
    );
  });

  Widget sheet(Widget child) => Scaffold(
    body: Align(alignment: Alignment.bottomCenter, child: child),
  );
  Game game(GameMode mode) => _fullGame(mode);
  final screens = <String, Widget Function()>{
    'ana ekran': () => const HomeScreen(),
    'yeni oyun': () => const NewGameScreen(),
    for (final m in [GameMode.okey101, GameMode.normalOkey])
      'masa ${m.name}': () => GameScreen(game: game(m)),
    for (final m in [GameMode.americano, GameMode.americanoSolo])
      'masa ${m.name}': () => AmericanoGameScreen(game: game(m)),
    'geçmiş': () => ScoreHistoryScreen(game: game(GameMode.okey101)),
    for (final m in GameMode.values)
      'istatistik ${m.name}': () => StatsScreen(game: game(m)),
    'eski oyunlar': () => const PastGamesScreen(),
    'karne': () => const CareerScreen(),
    'kurallar': () => const GameRulesScreen(),
    'puan girişi': () {
      final g = game(GameMode.okey101);
      return sheet(
        ScoreInputDialog(
          player: g.team1.player1,
          currentRound: 12,
          allPlayers: g.allPlayers,
        ),
      );
    },
    'el sonu': () => sheet(BulkRoundEndDialog(game: game(GameMode.okey101))),
    'klasik el sonu': () {
      final g = game(GameMode.normalOkey);
      return sheet(
        NormalOkeyRoundEndDialog(game: g, initialWinnerId: g.team1.player1.id),
      );
    },
    'americano el sonu': () => sheet(
      AmericanoRoundScoreDialog(
        game: game(GameMode.americano),
        roundNumber: 12,
      ),
    ),
    'americano ceza': () => sheet(
      AmericanoPenaltyDialog(player: game(GameMode.americano).team1.player1),
    ),
    'hesaplayıcı': () => sheet(
      const CalculatorDialog(
        title: 'Muhammed Abdurrahman Yılmazoğlu — Kalan Taşlar',
        cantOpenPoints: 202,
        initialNumbers: [13, 13, 12, 12, 11, 11, 10, 10, 9, 9, 13, 13],
      ),
    ),
    'ayarlar': () => sheet(const SettingsSheet()),
    'paylaşım kartı': () => SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: GameShareCard(
          game: _fullGame(GameMode.okey101, isFinished: true),
        ),
      ),
    ),
  };

  for (final (width, scale) in [(360.0, 1.0), (360.0, 1.3), (320.0, 1.0)]) {
    for (final language in Localization.supportedLanguages) {
      testWidgets('$width genişlik, $scale yazı, $language: taşma yok', (
        tester,
      ) async {
        await tester.runAsync(() => initTestApp(language: language));
        for (final mode in GameMode.values) {
          await StorageService.saveGame(
            _fullGame(mode, id: mode.name, isFinished: mode.index.isEven),
          );
        }
        await StorageService.saveActiveGame(_fullGame(GameMode.okey101));

        final overflows = <String>{};
        final original = FlutterError.onError;
        var current = '';
        FlutterError.onError = (details) {
          final text = details.toString();
          final place = RegExp(r'lib/\S+\.dart:\d+').firstMatch(text)?.group(0);
          overflows.add(
            '$current | $place | ${details.exceptionAsString().split('\n').first}',
          );
        };
        try {
          for (final MapEntry(:key, :value) in screens.entries) {
            current = key;
            await tester.pumpWidget(const SizedBox());
            await pumpScreen(
              tester,
              value(),
              size: Size(width, 720),
              textScale: scale,
            );
            // Uzun listelerde ekran dışında kalan satırlar da kurulsun
            final scrollable = find.byType(Scrollable);
            if (scrollable.evaluate().isEmpty) continue;
            if (key == 'eski oyunlar') {
              await tester.tap(
                find.text(Localization.t('past_games.show_breakdown')).first,
              );
              await tester.pumpAndSettle();
            }
            for (var i = 0; i < 12; i++) {
              await tester.drag(scrollable.first, const Offset(0, -500));
              await tester.pump(const Duration(milliseconds: 300));
            }
          }
          await tester.pumpWidget(const SizedBox());
        } finally {
          FlutterError.onError = original;
        }
        expect(overflows, isEmpty, reason: overflows.join('\n'));
      }, variant: noAds);
    }
  }
}
