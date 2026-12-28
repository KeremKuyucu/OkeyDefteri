import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../services/ad_service.dart';
import '../l10n/l10n.dart';
import '../services/settings_service.dart';
import '../services/share_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner_widget.dart';
import '../widgets/americano_penalty_dialog.dart';
import '../widgets/americano_rules_dialog.dart';
import '../widgets/americano_score_dialog.dart';
import '../widgets/game_share_card.dart';
import '../widgets/player_card.dart';
import '../widgets/team_score_bar.dart';
import 'score_history_screen.dart';
import 'stats_screen.dart';

class AmericanoGameScreen extends StatefulWidget {
  final Game game;

  const AmericanoGameScreen({super.key, required this.game});

  @override
  State<AmericanoGameScreen> createState() => _AmericanoGameScreenState();
}

class _AmericanoGameScreenState extends State<AmericanoGameScreen> {
  late Game _game;

  /// Reklam kapanana kadar ikinci dokunuş bir tur daha atlatmasın
  bool _isAdvancing = false;

  @override
  void initState() {
    super.initState();
    _game = widget.game;
    AdService.loadInterstitialAd();
  }

  Future<void> _saveGame() async {
    await StorageService.saveActiveGame(_game);
  }

  AmericanoRound? get _currentRound =>
      AmericanoRound.forRound(_game.currentRound);

  bool _isPlayerLeading(Player player) {
    final hasAnyScore = _game.allPlayers.any((p) => p.scores.isNotEmpty);
    if (!hasAnyScore) return false;
    return _game.leadingPlayer?.id == player.id;
  }

  void _showSnackBar(
    String message, {
    Color? backgroundColor,
    Color? foregroundColor,
    Duration duration = const Duration(seconds: 3),
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: foregroundColor != null
              ? TextStyle(
                  color: foregroundColor,
                  fontWeight: FontWeight.w600,
                )
              : null,
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        duration: duration,
      ),
    );
  }

  Future<void> _openPenaltyDialog(Player player) async {
    if (_game.isFinished) {
      _showSnackBar(context.l10n.gameFinished);
      return;
    }
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrate();

    final result = await AmericanoPenaltyDialog.show(context, player: player);
    if (!mounted || result == null) return;

    final islek = result['islek'] ?? false;
    final hile = result['hile'] ?? false;
    if (!islek && !hile) return;

    final now = DateTime.now();
    setState(() {
      if (islek) {
        player.scores.add(ScoreEntry(
          id: '${now.millisecondsSinceEpoch}_${player.id}_islek',
          type: ScoreType.americanoIslek,
          points: 50,
          timestamp: now,
          roundNumber: _game.currentRound,
        ));
      }
      if (hile) {
        player.scores.add(ScoreEntry(
          id: '${now.millisecondsSinceEpoch}_${player.id}_hile',
          type: ScoreType.americanoHile,
          points: 50,
          timestamp: now,
          roundNumber: _game.currentRound,
        ));
      }
    });
    await _saveGame();
  }

  Future<void> _openRoundEndDialog() async {
    if (_game.isFinished) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrateHeavy();

    final results = await AmericanoRoundScoreDialog.show(
      context,
      game: _game,
      roundNumber: _game.currentRound,
    );

    if (!mounted || results == null) return;

    setState(() {
      for (final entry in results) {
        final player = _game.allPlayers.firstWhere((p) => p.id == entry.key);
        player.scores.addAll(entry.value);
      }
    });
    await _saveGame();

    final winnerEntry = results.firstWhere(
      (e) => e.value.any((s) =>
          s.type == ScoreType.americanoKazandi ||
          s.type == ScoreType.americanoOkeyAtarakBitti),
      orElse: () => MapEntry('', []),
    );
    if (winnerEntry.key.isNotEmpty && mounted) {
      final winner =
          _game.allPlayers.firstWhere((p) => p.id == winnerEntry.key);
      final isOkey = winnerEntry.value
          .any((s) => s.type == ScoreType.americanoOkeyAtarakBitti);
      final scoreColors = OkeyScoreColors.of(context);
      _showSnackBar(
        isOkey
            ? context.l10n.americanoRoundWinnerOkey(winner.name)
            : context.l10n.americanoRoundWinner(winner.name),
        backgroundColor:
            isOkey ? scoreColors.specialContainer : scoreColors.goodContainer,
        foregroundColor: isOkey
            ? scoreColors.onSpecialContainer
            : scoreColors.onGoodContainer,
      );
    }
  }

  void _undoLastScore(Player player) {
    if (_game.isFinished) return;
    if (player.scores.isEmpty) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrateHeavy();

    final lastScore = player.scores.last;
    final points = lastScore.effectivePoints;
    final scoreStr =
        '${points > 0 ? "+" : ""}$points (${lastScore.type.label(context.l10n)})';

    showDialog<void>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final colorScheme = theme.colorScheme;
        final scoreColors = OkeyScoreColors.of(ctx);

        return AlertDialog(
          icon: Icon(Icons.undo_rounded, color: colorScheme.error),
          title: Text(context.l10n.gameUndoScoreTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.gameProcessCancel(player.name, scoreStr),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Text(
                      lastScore.type.emoji,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${lastScore.type.label(context.l10n)} • ${context.l10n.gameRound(lastScore.roundNumber)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                    Text(
                      '${points > 0 ? "+" : ""}$points',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scoreColors.forScore(
                          points,
                          colorScheme,
                        ),
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.l10n.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.onErrorContainer,
              ),
              onPressed: () {
                setState(() => player.scores.removeLast());
                _saveGame();
                Navigator.pop(ctx);
              },
              child: Text(context.l10n.commonUndo),
            ),
          ],
        );
      },
    );
  }

  void _advanceRound() {
    _isAdvancing = false;
    if (!mounted) return;
    setState(() {
      _game.currentRound++;
    });
    _saveGame();

    final isLast = _game.currentRound == 12;
    final colorScheme = Theme.of(context).colorScheme;
    _showSnackBar(
      isLast
          ? context.l10n.americanoLastRound
          : context.l10n.americanoRoundOf(_game.currentRound),
      backgroundColor: isLast ? colorScheme.tertiaryContainer : null,
      foregroundColor: isLast ? colorScheme.onTertiaryContainer : null,
    );
  }

  void _nextRound() {
    if (_game.isFinished || _isAdvancing) return;
    if (_game.currentRound >= 12) {
      _endGame();
      return;
    }
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrateHeavy();

    _isAdvancing = true;
    AdService.showInterstitialAd(onDismissed: _advanceRound);
  }

  void _endGame() {
    if (_game.isFinished) return;
    AudioVibrationService.playClickSound();
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final colorScheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          icon: Icon(Icons.flag_rounded, color: colorScheme.error),
          title: Text(context.l10n.gameEndGame),
          content: Text(context.l10n.gameEndGameConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.l10n.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.onErrorContainer,
              ),
              onPressed: () async {
                if (_game.isFinished) return;
                // Ana ekran dönüşte kaydı okuduğundan önce yazılması beklenir
                await StorageService.finishGame(_game);
                if (!mounted || !ctx.mounted) return;
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              child: Text(context.l10n.commonYes),
            ),
          ],
        );
      },
    );
  }

  void _showRules() {
    AmericanoRulesDialog.show(context, currentRound: _game.currentRound);
  }

  Future<void> _openHistory() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (ctx) => ScoreHistoryScreen(game: _game),
      ),
    );
    // Geçmişten puan silinmiş olabilir
    if (mounted) setState(() {});
  }

  Future<void> _shareGame() async {
    final shareKey = GlobalKey();
    final overlayState = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -9999,
        top: -9999,
        child: Material(
          color: Colors.transparent,
          child: RepaintBoundary(
            key: shareKey,
            child: GameShareCard(game: _game),
          ),
        ),
      ),
    );
    overlayState.insert(entry);
    await Future.delayed(const Duration(milliseconds: 200));
    await ShareService.shareGameCard(repaintKey: shareKey, game: _game);
    entry.remove();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final round = _currentRound;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              context.l10n.americanoModeName,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              context.l10n.americanoRoundOf(_game.currentRound),
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            itemBuilder: (ctx) => [
              _popupItem(
                ctx,
                'history',
                Icons.history_rounded,
                context.l10n.gameHistory,
              ),
              _popupItem(
                ctx,
                'stats',
                Icons.bar_chart_rounded,
                context.l10n.gameStats,
              ),
              _popupItem(
                ctx,
                'rules',
                Icons.menu_book_rounded,
                context.l10n.americanoGameRules,
              ),
              _popupItem(
                ctx,
                'share',
                Icons.share_rounded,
                context.l10n.commonShare,
              ),
              if (!_game.isFinished)
                _popupItem(
                  ctx,
                  'end',
                  Icons.flag_rounded,
                  context.l10n.gameEndGame,
                  isDestructive: true,
                ),
            ],
            onSelected: (value) {
              switch (value) {
                case 'history':
                  _openHistory();
                case 'stats':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (ctx) => StatsScreen(game: _game),
                    ),
                  );
                case 'rules':
                  _showRules();
                case 'share':
                  _shareGame();
                case 'end':
                  _endGame();
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (round != null) _buildRoundBanner(context, round),
            const SizedBox(height: 6),
            if (!_game.isAmericanoSolo)
              TeamScoreBar(team1: _game.team1, team2: _game.team2),
            if (!_game.isAmericanoSolo) const SizedBox(height: 4),
            const SizedBox(height: 4),
            Expanded(child: _buildGameTable(context)),
            const AdBannerWidget(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomAppBar(context),
    );
  }

  Widget _buildRoundBanner(BuildContext context, AmericanoRound round) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLast = _game.currentRound == 12;

    final bgColor = isLast
        ? colorScheme.tertiaryContainer
        : colorScheme.surfaceContainerHigh;
    final fgColor =
        isLast ? colorScheme.onTertiaryContainer : colorScheme.onSurface;
    final subColor = isLast
        ? colorScheme.onTertiaryContainer.withValues(alpha: 0.78)
        : colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card.filled(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _showRules,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Text(round.emoji, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.americanoRoundOf(_game.currentRound),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: subColor,
                          fontWeight: FontWeight.w600,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      Text(
                        round.title(context.l10n),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: fgColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.info_outline_rounded, color: subColor, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PopupMenuItem<String> _popupItem(
    BuildContext context,
    String value,
    IconData icon,
    String label, {
    bool isDestructive = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final fg = isDestructive ? colorScheme.error : colorScheme.onSurface;
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(
            icon,
            color: isDestructive
                ? colorScheme.error
                : colorScheme.onSurfaceVariant,
            size: 20,
          ),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: fg)),
        ],
      ),
    );
  }

  Widget _buildGameTable(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isTeamMode = !_game.isAmericanoSolo;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth =
            (constraints.maxWidth.clamp(0.0, 520.0) - 24).clamp(240.0, 496.0);
        final availableHeight = constraints.maxHeight;
        final tableSize = math
            .min(availableWidth * 0.36, availableHeight * 0.34)
            .clamp(96.0, 172.0);
        const double gap = 10.0;
        final sideCardMaxWidth =
            ((availableWidth - tableSize - gap * 2) / 2).clamp(84.0, 118.0);

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: availableHeight,
              maxWidth: 520,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PlayerCard(
                      player: _game.team1.player1,
                      team: _game.team1,
                      position: 0,
                      isLeading: _isPlayerLeading(_game.team1.player1),
                      hideCiftliToggle: true,
                      onTap: () => _openPenaltyDialog(_game.team1.player1),
                      onLongPress: () => _undoLastScore(_game.team1.player1),
                    ),
                    const SizedBox(height: gap),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PlayerCard(
                          player: _game.team2.player2,
                          team: _game.team2,
                          position: 3,
                          isTeamTwo: isTeamMode,
                          maxWidth: sideCardMaxWidth,
                          isLeading: _isPlayerLeading(_game.team2.player2),
                          hideCiftliToggle: true,
                          onTap: () => _openPenaltyDialog(_game.team2.player2),
                          onLongPress: () =>
                              _undoLastScore(_game.team2.player2),
                        ),
                        const SizedBox(width: gap),

                        // Ortadaki sade M3 masa karesi
                        Material(
                          color: _game.isFinished
                              ? colorScheme.surfaceContainerHighest
                              : colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(28),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: _openRoundEndDialog,
                            child: SizedBox(
                              width: tableSize,
                              height: tableSize,
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.scoreboard_outlined,
                                        size: tableSize < 120 ? 24 : 32,
                                        color: _game.isFinished
                                            ? colorScheme.onSurfaceVariant
                                            : colorScheme.onPrimaryContainer,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        context.l10n.americanoRoundEnd,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color: _game.isFinished
                                              ? colorScheme.onSurfaceVariant
                                              : colorScheme.onPrimaryContainer,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: gap),

                        PlayerCard(
                          player: _game.team2.player1,
                          team: _game.team2,
                          position: 1,
                          isTeamTwo: isTeamMode,
                          maxWidth: sideCardMaxWidth,
                          isLeading: _isPlayerLeading(_game.team2.player1),
                          hideCiftliToggle: true,
                          onTap: () => _openPenaltyDialog(_game.team2.player1),
                          onLongPress: () =>
                              _undoLastScore(_game.team2.player1),
                        ),
                      ],
                    ),
                    const SizedBox(height: gap),
                    PlayerCard(
                      player: _game.team1.player2,
                      team: _game.team1,
                      position: 2,
                      isLeading: _isPlayerLeading(_game.team1.player2),
                      hideCiftliToggle: true,
                      onTap: () => _openPenaltyDialog(_game.team1.player2),
                      onLongPress: () => _undoLastScore(_game.team1.player2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomAppBar(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BottomAppBar(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: context.l10n.gameHistory,
            icon: const Icon(Icons.history_rounded),
            onPressed: _openHistory,
          ),
          const SizedBox(width: 6),
          IconButton.filledTonal(
            tooltip: context.l10n.gameStats,
            icon: const Icon(Icons.bar_chart_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (ctx) => StatsScreen(game: _game)),
            ),
          ),
          if (!_game.isFinished) ...[
            const SizedBox(width: 6),
            IconButton.filledTonal(
              tooltip: context.l10n.americanoRoundEnd,
              icon: const Icon(Icons.edit_note_rounded),
              onPressed: _openRoundEndDialog,
            ),
            const SizedBox(width: 6),
            IconButton.filledTonal(
              tooltip: context.l10n.gameEndGame,
              style: IconButton.styleFrom(
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.onErrorContainer,
              ),
              icon: const Icon(Icons.flag_rounded),
              onPressed: _endGame,
            ),
          ],
          const SizedBox(width: 6),
          if (!_game.isFinished)
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: FloatingActionButton.extended(
                  elevation: 0,
                  highlightElevation: 0,
                  onPressed: _nextRound,
                  icon: const Icon(Icons.skip_next_rounded),
                  label: Text(context.l10n.gameNextRound),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
