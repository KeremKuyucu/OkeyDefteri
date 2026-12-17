import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okey_defteri/models/game_models.dart';
import 'package:okey_defteri/screens/americano_game_screen.dart';
import 'package:okey_defteri/screens/career_screen.dart';
import 'package:okey_defteri/screens/game_rules_screen.dart';
import 'package:okey_defteri/screens/game_screen.dart';
import 'package:okey_defteri/screens/new_game_screen.dart';
import 'package:okey_defteri/screens/past_games_screen.dart';
import 'package:okey_defteri/screens/score_history_screen.dart';
import 'package:okey_defteri/screens/stats_screen.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/settings_service.dart';
import 'package:okey_defteri/theme/app_theme.dart';
import 'package:okey_defteri/widgets/americano_score_dialog.dart';
import 'package:okey_defteri/widgets/bulk_round_end_dialog.dart';
import 'package:okey_defteri/widgets/game_share_card.dart';
import 'package:okey_defteri/widgets/home_quick_tips_widget.dart';
import 'package:okey_defteri/widgets/normal_okey_round_end_dialog.dart';
import 'package:okey_defteri/widgets/player_card.dart';
import 'package:okey_defteri/widgets/score_input_dialog.dart';
import 'package:okey_defteri/widgets/score_trend_chart.dart';
import 'package:okey_defteri/widgets/settings_sheet.dart';
import 'package:okey_defteri/widgets/team_score_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final bright = math.max(l1, l2);
  final dark = math.min(l1, l2);
  return (bright + 0.05) / (dark + 0.05);
}

Game _sampleGame({GameMode mode = GameMode.okey101}) {
  final p1 = Player(id: 'p1', name: 'Ali', seatIndex: 0)
    ..scores.add(ScoreEntry(
      id: 's1',
      type: ScoreType.normalBitti,
      points: -101,
      timestamp: DateTime(2026, 12, 17),
      roundNumber: 1,
    ));
  final p2 = Player(id: 'p2', name: 'Veli', seatIndex: 1)
    ..scores.add(ScoreEntry(
      id: 's2',
      type: ScoreType.islekAtti,
      points: 101,
      timestamp: DateTime(2026, 12, 17),
      roundNumber: 1,
    ));
  final p3 = Player(id: 'p3', name: 'Ayşe', seatIndex: 2);
  final p4 = Player(id: 'p4', name: 'Fatma', seatIndex: 3);

  return Game(
    id: 'test_game_m3',
    createdAt: DateTime(2026, 12, 17),
    gameMode: mode,
    team1: Team(id: 't1', name: 'Takım 1', player1: p1, player2: p3),
    team2: Team(id: 't2', name: 'Takım 2', player1: p2, player2: p4),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'app_language': 'tur',
      'theme_mode': 'system',
      'use_dynamic_color': false,
      'seed_palette': 'feltGreen',
    });
    await SettingsService.init();
    await Localization.init();
  });

  group('Material 3 Theme & Contrast Verification', () {
    for (final palette in OkeySeedPalette.values) {
      for (final brightness in [Brightness.light, Brightness.dark]) {
        test(
          '${palette.name} (${brightness.name}) meets WCAG contrast and dark surface limits',
          () {
            final scheme = AppTheme.buildColorScheme(
              brightness: brightness,
              useDynamicColor: false,
              seedPalette: palette,
            );
            final theme = AppTheme.buildTheme(scheme);
            final scoreColors = theme.extension<OkeyScoreColors>()!;

            expect(theme.useMaterial3, isTrue);
            expect(
              _contrastRatio(scheme.surface, scheme.onSurface),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              _contrastRatio(scheme.surfaceContainerLow, scheme.onSurface),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              _contrastRatio(scheme.surfaceContainerHigh, scheme.onSurface),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              _contrastRatio(scheme.primaryContainer, scheme.onPrimaryContainer),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              _contrastRatio(
                scheme.secondaryContainer,
                scheme.onSecondaryContainer,
              ),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              _contrastRatio(scheme.errorContainer, scheme.onErrorContainer),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              _contrastRatio(
                scoreColors.goodContainer,
                scoreColors.onGoodContainer,
              ),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              _contrastRatio(
                scoreColors.penaltyContainer,
                scoreColors.onPenaltyContainer,
              ),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              _contrastRatio(
                scoreColors.warningContainer,
                scoreColors.onWarningContainer,
              ),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              _contrastRatio(
                scoreColors.specialContainer,
                scoreColors.onSpecialContainer,
              ),
              greaterThanOrEqualTo(4.5),
            );

            if (brightness == Brightness.dark) {
              expect(scheme.surface.computeLuminance(), lessThan(0.05));
              expect(
                scheme.surfaceContainerLow.computeLuminance(),
                lessThan(0.08),
              );
              expect(
                scheme.surfaceContainerHigh.computeLuminance(),
                lessThan(0.10),
              );
              expect(
                scheme.surfaceContainerHighest.computeLuminance(),
                lessThan(0.12),
              );
            }
          },
        );
      }
    }

    test('OkeyScoreColors harmonizes and respects isHigherBetter', () {
      final scheme = AppTheme.buildColorScheme(
        brightness: Brightness.dark,
        useDynamicColor: false,
        seedPalette: OkeySeedPalette.oceanBlue,
      );
      final scoreColors = OkeyScoreColors.fromColorScheme(scheme);

      // 101: negative is good, positive is penalty
      expect(scoreColors.forScore(-101, scheme), equals(scoreColors.good));
      expect(scoreColors.forScore(101, scheme), equals(scoreColors.penalty));
      expect(scoreColors.forScore(0, scheme), equals(scheme.onSurface));

      // Normal Okey: positive is good, negative is penalty
      expect(
        scoreColors.forScore(2, scheme, isHigherBetter: true),
        equals(scoreColors.good),
      );
      expect(
        scoreColors.forScore(-1, scheme, isHigherBetter: true),
        equals(scoreColors.penalty),
      );

      // copyWith and lerp work cleanly
      final lerped = scoreColors.lerp(scoreColors.copyWith(), 0.5);
      expect(lerped.good, equals(scoreColors.good));
    });

    test('SettingsService persists theme mode, dynamic color and seed palette',
        () async {
      await SettingsService.setThemeMode(ThemeMode.dark);
      await SettingsService.setUseDynamicColor(true);
      await SettingsService.setSeedPalette(OkeySeedPalette.terracotta);

      expect(SettingsService.getThemeMode(), ThemeMode.dark);
      expect(SettingsService.getUseDynamicColor(), isTrue);
      expect(SettingsService.getSeedPalette(), OkeySeedPalette.terracotta);
      expect(SettingsService.themeNotifier.value.themeMode, ThemeMode.dark);
      expect(SettingsService.themeNotifier.value.useDynamicColor, isTrue);
      expect(
        SettingsService.themeNotifier.value.seedPalette,
        OkeySeedPalette.terracotta,
      );

      // Re-init reads back persisted values from SharedPreferences
      await SettingsService.init();
      expect(SettingsService.getThemeMode(), ThemeMode.dark);
      expect(SettingsService.getUseDynamicColor(), isTrue);
      expect(SettingsService.getSeedPalette(), OkeySeedPalette.terracotta);

      await SettingsService.setQuickTipsDismissed(true);
      expect(SettingsService.getQuickTipsDismissed(), isTrue);
      await SettingsService.init();
      expect(SettingsService.getQuickTipsDismissed(), isTrue);
    });
  });

  group('Material 3 Widget Tests (Light & Dark)', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'GameScreen renders M3 BottomAppBar, FAB, TeamScoreBar and 4 PlayerCards in ${brightness.name}',
        (tester) async {
          final scheme = AppTheme.buildColorScheme(
            brightness: brightness,
            useDynamicColor: false,
            seedPalette: OkeySeedPalette.feltGreen,
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.buildTheme(scheme),
              home: GameScreen(game: _sampleGame()),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(BottomAppBar), findsOneWidget);
          expect(find.byType(FloatingActionButton), findsOneWidget);
          expect(find.byType(TeamScoreBar), findsOneWidget);
          expect(find.byType(PlayerCard), findsNWidgets(4));
        },
      );

      testWidgets(
        'AmericanoGameScreen renders cleanly in ${brightness.name}',
        (tester) async {
          final scheme = AppTheme.buildColorScheme(
            brightness: brightness,
            useDynamicColor: false,
            seedPalette: OkeySeedPalette.lavender,
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.buildTheme(scheme),
              home: AmericanoGameScreen(
                game: _sampleGame(mode: GameMode.americano),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(BottomAppBar), findsOneWidget);
          expect(find.byType(FloatingActionButton), findsOneWidget);
          expect(find.byType(PlayerCard), findsNWidgets(4));
        },
      );
    }

    testWidgets(
      'SettingsSheet updates ThemeMode, Material You toggle and seed palette',
      (tester) async {
        final scheme = AppTheme.buildColorScheme(
          brightness: Brightness.dark,
          useDynamicColor: false,
          seedPalette: OkeySeedPalette.feltGreen,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.buildTheme(scheme),
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: FilledButton(
                    onPressed: () => SettingsSheet.show(context),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        expect(find.byType(SegmentedButton<ThemeMode>), findsOneWidget);
        expect(find.byType(SwitchListTile), findsWidgets);
        expect(
          find.text(Localization.t('settings.theme_preview_title')),
          findsOneWidget,
        );
        expect(
          find.text(Localization.t('settings.import_export')),
          findsNothing,
        );

        // Select Dark theme
        await tester.tap(find.text(Localization.t('settings.theme_dark')));
        await tester.pumpAndSettle();
        expect(SettingsService.getThemeMode(), ThemeMode.dark);

        // Select Terracotta palette (dynamic color is off)
        final terracottaFinder =
            find.text(Localization.t('settings.palette_terracotta'));
        await tester.ensureVisible(terracottaFinder);
        await tester.pumpAndSettle();
        await tester.tap(terracottaFinder);
        await tester.pumpAndSettle();
        expect(SettingsService.getSeedPalette(), OkeySeedPalette.terracotta);

        // Toggle Material You switch on
        final dynamicSwitchFinder =
            find.text(Localization.t('settings.dynamic_color'));
        await tester.ensureVisible(dynamicSwitchFinder);
        await tester.pumpAndSettle();
        await tester.tap(dynamicSwitchFinder);
        await tester.pumpAndSettle();
        expect(SettingsService.getUseDynamicColor(), isTrue);
      },
    );

    testWidgets('CalculatorDialog sums 1-13 tile values and Americano bonuses',
        (tester) async {
      final scheme = AppTheme.buildColorScheme(
        brightness: Brightness.light,
        useDynamicColor: false,
        seedPalette: OkeySeedPalette.oceanBlue,
      );
      int? calcResult;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(scheme),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  onPressed: () async {
                    calcResult = await CalculatorDialog.show(
                      context,
                      title: 'Hesaplayıcı',
                      isAmericano: true,
                    );
                  },
                  child: const Text('Calc'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Calc'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('13'));
      await tester.tap(find.text('7'));
      await tester.tap(find.text(Localization.t('game.calc_okey_bonus')));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.check_circle_outline_rounded));
      await tester.pumpAndSettle();

      expect(calcResult, equals(50));
    });

    testWidgets('HomeQuickTipsWidget invokes onDismiss callback',
        (tester) async {
      final scheme = AppTheme.buildColorScheme(
        brightness: Brightness.light,
        useDynamicColor: false,
        seedPalette: OkeySeedPalette.feltGreen,
      );
      var dismissed = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(scheme),
          home: Scaffold(
            body: HomeQuickTipsWidget(
              onDismiss: () => dismissed = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(dismissed, isTrue);
    });

    testWidgets(
      'ScoreInputDialog uses English localization without hardcoded Turkish text',
      (tester) async {
        await tester.runAsync(() => Localization.changeLanguage('eng'));
        final scheme = AppTheme.buildColorScheme(
          brightness: Brightness.dark,
          useDynamicColor: false,
          seedPalette: OkeySeedPalette.lavender,
        );
        final game = _sampleGame();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.buildTheme(scheme),
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: FilledButton(
                    onPressed: () => ScoreInputDialog.show(
                      context,
                      player: game.team1.player1,
                      currentRound: 1,
                      allPlayers: game.allPlayers,
                    ),
                    child: const Text('OpenScore'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('OpenScore'));
        await tester.pumpAndSettle();

        expect(find.text('FINISH'), findsOneWidget);
        expect(find.text('PENALTY'), findsOneWidget);
        expect(find.text('BİTİRME'), findsNothing);
        expect(find.text('CEZA'), findsNothing);

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();
        await tester.runAsync(() => Localization.changeLanguage('tur'));
      },
    );

    testWidgets('BulkRoundEndDialog renders cleanly', (tester) async {
      final scheme = AppTheme.buildColorScheme(
        brightness: Brightness.dark,
        useDynamicColor: false,
        seedPalette: OkeySeedPalette.terracotta,
      );
      final game = _sampleGame();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(scheme),
          home: Scaffold(body: BulkRoundEndDialog(game: game)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SegmentedButton<bool>), findsOneWidget);
      expect(find.byType(FilterChip), findsNWidgets(4));
    });

    testWidgets('StatsScreen renders SliverAppBar and ScoreTrendChart',
        (tester) async {
      final scheme = AppTheme.buildColorScheme(
        brightness: Brightness.dark,
        useDynamicColor: false,
        seedPalette: OkeySeedPalette.terracotta,
      );
      final game = _sampleGame();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(scheme),
          home: StatsScreen(game: game),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StatsScreen), findsOneWidget);
      expect(find.byType(SliverAppBar), findsOneWidget);
      expect(find.byType(ScoreTrendChart), findsOneWidget);
    });

    testWidgets('ScoreHistoryScreen and GameRulesScreen render cleanly',
        (tester) async {
      final scheme = AppTheme.buildColorScheme(
        brightness: Brightness.dark,
        useDynamicColor: false,
        seedPalette: OkeySeedPalette.terracotta,
      );
      final game = _sampleGame();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(scheme),
          home: ScoreHistoryScreen(game: game),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ScoreHistoryScreen), findsOneWidget);
      expect(find.byType(SliverAppBar), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(scheme),
          home: const GameRulesScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TabBar), findsOneWidget);
    });

    testWidgets(
      'PastGamesScreen, CareerScreen, NewGameScreen and dialogs render cleanly',
      (tester) async {
        final scheme = AppTheme.buildColorScheme(
          brightness: Brightness.dark,
          useDynamicColor: false,
          seedPalette: OkeySeedPalette.terracotta,
        );
        final game = _sampleGame();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.buildTheme(scheme),
            home: const PastGamesScreen(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(PastGamesScreen), findsOneWidget);
        expect(find.byType(SliverAppBar), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.buildTheme(scheme),
            home: const CareerScreen(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(CareerScreen), findsOneWidget);
        expect(find.byType(SliverAppBar), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.buildTheme(scheme),
            home: const NewGameScreen(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(FilledButton), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.buildTheme(scheme),
            home: Scaffold(
              body: NormalOkeyRoundEndDialog(
                game: _sampleGame(mode: GameMode.normalOkey),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SegmentedButton<bool>), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.buildTheme(scheme),
            home: Scaffold(
              body: AmericanoRoundScoreDialog(
                game: _sampleGame(mode: GameMode.americano),
                roundNumber: 1,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SegmentedButton<bool>), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.buildTheme(scheme),
            home: Scaffold(
              body: SingleChildScrollView(
                child: GameShareCard(game: game),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(GameShareCard), findsOneWidget);
      },
    );
  });
}
