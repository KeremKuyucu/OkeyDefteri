import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../services/ad_service.dart';
import '../services/localization_service.dart';
import '../services/settings_service.dart';
import '../services/share_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner_widget.dart';
import '../widgets/bulk_round_end_dialog.dart';
import '../widgets/game_share_card.dart';
import '../widgets/katlamali_threshold_bar.dart';
import '../widgets/normal_okey_round_end_dialog.dart';
import '../widgets/player_card.dart';
import '../widgets/score_input_dialog.dart';
import '../widgets/team_score_bar.dart';
import 'score_history_screen.dart';
import 'stats_screen.dart';

class GameScreen extends StatefulWidget {
  final Game game;

  const GameScreen({super.key, required this.game});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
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

  bool _isRoundEnding(ScoreType type) =>
      type.isFinishType ||
      type == ScoreType.eldeKalanTaslar ||
      type == ScoreType.acamadi;

  bool _hasTurnEndingScoreInCurrentRound() {
    for (final p in _game.allPlayers) {
      final hasEnd = p.scores.any(
        (s) =>
            s.roundNumber == _game.currentRound &&
            _isRoundEnding(s.type),
      );
      if (hasEnd) return true;
    }
    return false;
  }

  bool _playerHasTurnEndingScoreInCurrentRound(Player player) {
    return player.scores.any(
      (s) =>
          s.roundNumber == _game.currentRound &&
          _isRoundEnding(s.type),
    );
  }

  bool _isPlayerLeading(Player player) {
    final hasAnyScore = _game.allPlayers.any((p) => p.scores.isNotEmpty);
    if (!hasAnyScore) return false;
    return _game.leadingPlayer?.id == player.id;
  }

  void _showSnackBar(
    String message, {
    Color? backgroundColor,
    Color? foregroundColor,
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
      ),
    );
  }

  Future<bool?> _confirmForgotRound() {
    final scoreColors = OkeyScoreColors.of(context);
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: scoreColors.warning,
        ),
        title: Text(Localization.t('game.forgot_round_title')),
        content: Text(Localization.t('game.forgot_round_message')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(Localization.t('common.cancel')),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(Localization.t('game.forgot_round_continue')),
          ),
        ],
      ),
    );
  }

  /// El sonunda açamayana bu puan yazılır; ×2 yalnız çift açmış oyuncuyadır.
  bool _isCantOpen(int points) => points == _game.rules.cantOpenPoints;

  ScoreType _remainingType(int points) =>
      _isCantOpen(points) ? ScoreType.acamadi : ScoreType.eldeKalanTaslar;

  Future<void> _openBulkRoundEndDialog() async {
    if (_game.isFinished) {
      _showSnackBar(Localization.t('game.finished'));
      return;
    }

    if (_game.isNormalOkey) {
      return _openNormalOkeyRoundEndDialog();
    }

    if (_hasTurnEndingScoreInCurrentRound()) {
      final shouldContinue = await _confirmForgotRound();
      if (shouldContinue != true) return;
    }

    if (!mounted) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrateHeavy();

    final result = await BulkRoundEndDialog.show(context, game: _game);
    if (!mounted || result == null) return;

    final noWinner = result['noWinner'] == true;
    final winnerId = result['winnerId'] as String?;
    final finishType = result['finishType'] as ScoreType?;
    final scores = result['scores'] as Map<String, int>;

    final now = DateTime.now();
    setState(() {
      if (noWinner || winnerId == null) {
        for (final player in _game.allPlayers) {
          final pts = scores[player.id] ?? 0;
          if (pts > 0) {
            player.scores.add(
              ScoreEntry(
                id: '${now.millisecondsSinceEpoch}_${player.id}_remaining',
                type: _remainingType(pts),
                points: pts,
                isCiftli: player.isCiftliGidiyor && !_isCantOpen(pts),
                timestamp: now,
                roundNumber: _game.currentRound,
              ),
            );
          }
        }
      } else {
        final finishMultiplier = finishType!.opponentMultiplier(
          isWinnerCiftli: _game.allPlayers
              .firstWhere((p) => p.id == winnerId)
              .isCiftliGidiyor,
        );
        for (final player in _game.allPlayers) {
          if (player.id == winnerId) {
            player.scores.add(
              ScoreEntry(
                id: '${now.millisecondsSinceEpoch}_${player.id}_finish',
                type: finishType,
                points: _game.rules.getPointsFor(finishType),
                isCiftli: player.isCiftliGidiyor,
                timestamp: now,
                roundNumber: _game.currentRound,
              ),
            );
          } else {
            final pts = scores[player.id] ?? 0;
            if (pts > 0) {
              player.scores.add(
                ScoreEntry(
                  id: '${now.millisecondsSinceEpoch}_${player.id}_remaining',
                  type: _remainingType(pts),
                  points: pts,
                  isCiftli: player.isCiftliGidiyor && !_isCantOpen(pts),
                  finishMultiplier: finishMultiplier,
                  timestamp: now,
                  roundNumber: _game.currentRound,
                ),
              );
            }
          }
        }
      }
    });
    await _saveGame();

    if (!mounted) return;
    final scoreColors = OkeyScoreColors.of(context);
    if (noWinner || winnerId == null) {
      _showSnackBar(
        Localization.t('game.no_winner_saved'),
        backgroundColor: scoreColors.warningContainer,
        foregroundColor: scoreColors.onWarningContainer,
      );
    } else {
      final winner = _game.allPlayers.firstWhere((p) => p.id == winnerId);
      _showSnackBar(
        '${winner.name} ${finishType!.emoji} ${finishType.label}',
        backgroundColor: scoreColors.goodContainer,
        foregroundColor: scoreColors.onGoodContainer,
      );
    }
  }

  Future<void> _openNormalOkeyRoundEndDialog([
    Player? preselectedPlayer,
  ]) async {
    if (_game.isFinished) {
      _showSnackBar(Localization.t('game.finished'));
      return;
    }

    if (_hasTurnEndingScoreInCurrentRound()) {
      final shouldContinue = await _confirmForgotRound();
      if (shouldContinue != true) return;
    }

    if (!mounted) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrateHeavy();

    final result = await NormalOkeyRoundEndDialog.show(
      context,
      game: _game,
      initialWinnerId: preselectedPlayer?.id,
    );

    if (!mounted || result == null) return;

    final noWinner = result['noWinner'] == true;
    final winnerId = result['winnerId'] as String?;
    final scoreType = result['scoreType'] as ScoreType?;
    final points = result['points'] as int? ?? 1;

    final now = DateTime.now();
    setState(() {
      if (!noWinner && winnerId != null && scoreType != null) {
        final winner = _game.allPlayers.firstWhere((p) => p.id == winnerId);
        winner.scores.add(
          ScoreEntry(
            id: '${now.millisecondsSinceEpoch}_${winner.id}_win',
            type: scoreType,
            points: points,
            timestamp: now,
            roundNumber: _game.currentRound,
          ),
        );
      }
    });
    await _saveGame();

    if (!mounted) return;
    final scoreColors = OkeyScoreColors.of(context);
    if (noWinner || winnerId == null) {
      _showSnackBar(
        Localization.t('game.no_winner_saved'),
        backgroundColor: scoreColors.warningContainer,
        foregroundColor: scoreColors.onWarningContainer,
      );
    } else {
      final winner = _game.allPlayers.firstWhere((p) => p.id == winnerId);
      _showSnackBar(
        '${winner.name} ${scoreType!.emoji} ${scoreType.label} (+$points)',
        backgroundColor: scoreColors.goodContainer,
        foregroundColor: scoreColors.onGoodContainer,
      );
    }
  }

  Future<void> _openScoreDialog(Player player) async {
    if (_game.isFinished) {
      _showSnackBar(Localization.t('game.finished'));
      return;
    }

    if (_game.isNormalOkey) {
      return _openNormalOkeyRoundEndDialog(player);
    }

    if (_playerHasTurnEndingScoreInCurrentRound(player)) {
      final shouldContinue = await _confirmForgotRound();
      if (shouldContinue != true) return;
    }

    if (!mounted) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrate();
    final result = await ScoreInputDialog.show(
      context,
      player: player,
      currentRound: _game.currentRound,
      allPlayers: _game.allPlayers,
    );

    if (result != null) {
      setState(() {
        player.scores.add(result);
      });
      await _saveGame();
    }
  }

  void _undoLastScore(Player player) {
    if (_game.isFinished) {
      _showSnackBar(Localization.t('game.finished'));
      return;
    }
    if (player.scores.isEmpty) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrateHeavy();

    final lastScore = player.scores.last;
    final points = lastScore.effectivePoints;
    final scoreStr =
        '${points > 0 ? "+" : ""}$points (${lastScore.type.label})';

    showDialog<void>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final colorScheme = theme.colorScheme;
        final scoreColors = OkeyScoreColors.of(ctx);

        return AlertDialog(
          icon: Icon(Icons.undo_rounded, color: colorScheme.error),
          title: Text(Localization.t('game.undo_score_title')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                Localization.t(
                  'game.process_cancel',
                  args: [player.name, scoreStr],
                ),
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
                        '${lastScore.type.label} • ${Localization.t('game.round', args: [lastScore.roundNumber])}',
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
                          isHigherBetter: _game.isNormalOkey,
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
              child: Text(Localization.t('common.cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.onErrorContainer,
              ),
              onPressed: () {
                setState(() {
                  player.scores.removeLast();
                });
                _saveGame();
                Navigator.pop(ctx);
              },
              child: Text(Localization.t('common.undo')),
            ),
          ],
        );
      },
    );
  }

  void _toggleCiftli(Player player) {
    if (_game.isFinished) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrate();
    setState(() {
      player.isCiftliGidiyor = !player.isCiftliGidiyor;
    });
    _saveGame();
  }

  bool get _showKatlamaliBar => !_game.isNormalOkey && _game.rules.isKatlamali;

  /// Baraj değişikliklerinin tek geçiş noktası: geri bildirim + kalıcı kayıt
  void _changeKatlamaliThreshold(VoidCallback change) {
    if (_game.isFinished) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrate();
    setState(change);
    _saveGame();
  }

  Future<void> _enterOpenedHand() async {
    if (_game.isFinished) return;
    final entered = await KatlamaliOpenedHandDialog.show(
      context,
      currentThreshold: _game.rules.currentKatlamaliThreshold,
    );
    if (entered == null || !mounted) return;
    _changeKatlamaliThreshold(
      () => _game.updateKatlamaliThreshold(entered + 1),
    );
  }

  void _advanceRound() {
    _isAdvancing = false;
    if (!mounted) return;
    setState(() {
      _game.currentRound++;
      if (_game.rules.isKatlamali) _game.resetKatlamaliThreshold();
      for (final p in _game.allPlayers) {
        p.isCiftliGidiyor = false;
      }
    });
    _saveGame();
    _showSnackBar(
      Localization.t('game.tour_start_info', args: [_game.currentRound]),
    );
  }

  void _nextRound() {
    if (_game.isFinished || _isAdvancing) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrateHeavy();

    _isAdvancing = true;
    AdService.showInterstitialAd(onDismissed: _advanceRound);
  }

  void _prevRound() {
    if (_game.isFinished) return;
    if (_game.currentRound <= 1) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrateHeavy();

    final prevRound = _game.currentRound - 1;
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final colorScheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          icon: Icon(Icons.replay_rounded, color: colorScheme.error),
          title: Text(Localization.t('game.prev_round_confirm_title')),
          content: Text(
            Localization.t('game.prev_round_confirm', args: [prevRound]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(Localization.t('common.cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.onErrorContainer,
              ),
              onPressed: () {
                setState(() {
                  for (final p in _game.allPlayers) {
                    p.scores.removeWhere(
                      (s) => s.roundNumber == _game.currentRound,
                    );
                    p.isCiftliGidiyor = false;
                  }
                  _game.currentRound = prevRound;
                  if (_game.rules.isKatlamali) {
                    _game.resetKatlamaliThreshold();
                  }
                });
                _saveGame();
                Navigator.pop(ctx);
                _showSnackBar(
                  Localization.t('game.round', args: [_game.currentRound]),
                  backgroundColor: colorScheme.errorContainer,
                  foregroundColor: colorScheme.onErrorContainer,
                );
              },
              child: Text(Localization.t('game.prev_round_undo')),
            ),
          ],
        );
      },
    );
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
          title: Text(Localization.t('game.end_game')),
          content: Text(Localization.t('game.end_game_confirm')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(Localization.t('common.cancel')),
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
              child: Text(Localization.t('common.yes')),
            ),
          ],
        );
      },
    );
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

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              _game.isNormalOkey
                  ? Localization.t('normal_okey.title')
                  : Localization.t('game.title'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              Localization.t('game.round', args: [_game.currentRound]),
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
                Localization.t('game.history'),
              ),
              _popupItem(
                ctx,
                'stats',
                Icons.bar_chart_rounded,
                Localization.t('game.stats'),
              ),
              _popupItem(
                ctx,
                'share',
                Icons.share_rounded,
                Localization.t('common.share'),
              ),
              if (!_game.isFinished && _game.currentRound > 1)
                _popupItem(
                  ctx,
                  'prev_round',
                  Icons.replay_rounded,
                  Localization.t('game.prev_round'),
                ),
              if (!_game.isFinished)
                _popupItem(
                  ctx,
                  'end',
                  Icons.flag_rounded,
                  Localization.t('game.end_game'),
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
                case 'share':
                  _shareGame();
                case 'prev_round':
                  _prevRound();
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
            const SizedBox(height: 4),
            TeamScoreBar(
              team1: _game.team1,
              team2: _game.team2,
              isHigherBetter: _game.isNormalOkey,
            ),
            const SizedBox(height: 4),
            if (_showKatlamaliBar)
              KatlamaliThresholdBar(
                threshold: _game.rules.currentKatlamaliThreshold,
                isReadOnly: _game.isFinished,
                onIncrement: () => _changeKatlamaliThreshold(
                  () => _game.updateKatlamaliThreshold(
                    _game.rules.currentKatlamaliThreshold + 1,
                  ),
                ),
                onDecrement: () => _changeKatlamaliThreshold(
                  () => _game.setKatlamaliThreshold(
                    _game.rules.currentKatlamaliThreshold - 1,
                  ),
                ),
                onReset: () =>
                    _changeKatlamaliThreshold(_game.resetKatlamaliThreshold),
                onEnterOpenedHand: _enterOpenedHand,
              ),
            Expanded(child: _buildGameTable(context)),
            const AdBannerWidget(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomAppBar(context),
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
                    // Üst oyuncu (seat 0)
                    PlayerCard(
                      player: _game.team1.player1,
                      team: _game.team1,
                      position: 0,
                      isLeading: _isPlayerLeading(_game.team1.player1),
                      isHigherScoreBetter: _game.isNormalOkey,
                      hideCiftliToggle: _game.isNormalOkey,
                      onTap: () => _openScoreDialog(_game.team1.player1),
                      onLongPress: () => _undoLastScore(_game.team1.player1),
                      onToggleCiftli: () => _toggleCiftli(_game.team1.player1),
                    ),
                    const SizedBox(height: gap),

                    // Orta Satır (Sol - Masa - Sağ)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PlayerCard(
                          player: _game.team2.player2,
                          team: _game.team2,
                          position: 3,
                          isTeamTwo: true,
                          maxWidth: sideCardMaxWidth,
                          isLeading: _isPlayerLeading(_game.team2.player2),
                          isHigherScoreBetter: _game.isNormalOkey,
                          hideCiftliToggle: _game.isNormalOkey,
                          onTap: () => _openScoreDialog(_game.team2.player2),
                          onLongPress: () =>
                              _undoLastScore(_game.team2.player2),
                          onToggleCiftli: () =>
                              _toggleCiftli(_game.team2.player2),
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
                            onTap: _openBulkRoundEndDialog,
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
                                        Icons.style_rounded,
                                        size: tableSize < 120 ? 24 : 32,
                                        color: _game.isFinished
                                            ? colorScheme.onSurfaceVariant
                                            : colorScheme.onPrimaryContainer,
                                      ),
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: (_game.isFinished
                                                  ? colorScheme.onSurfaceVariant
                                                  : colorScheme
                                                      .onPrimaryContainer)
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          Localization.t(
                                            'game.round',
                                            args: [_game.currentRound],
                                          ),
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            color: _game.isFinished
                                                ? colorScheme.onSurfaceVariant
                                                : colorScheme
                                                    .onPrimaryContainer,
                                            fontWeight: FontWeight.w700,
                                            fontFeatures:
                                                AppTheme.tabularFigures,
                                          ),
                                        ),
                                      ),
                                      if (!_game.isFinished) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          Localization.t('game.enter_round_end'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: colorScheme
                                                .onPrimaryContainer
                                                .withValues(alpha: 0.8),
                                            fontWeight: FontWeight.w600,
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ],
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
                          isTeamTwo: true,
                          maxWidth: sideCardMaxWidth,
                          isLeading: _isPlayerLeading(_game.team2.player1),
                          isHigherScoreBetter: _game.isNormalOkey,
                          hideCiftliToggle: _game.isNormalOkey,
                          onTap: () => _openScoreDialog(_game.team2.player1),
                          onLongPress: () =>
                              _undoLastScore(_game.team2.player1),
                          onToggleCiftli: () =>
                              _toggleCiftli(_game.team2.player1),
                        ),
                      ],
                    ),
                    const SizedBox(height: gap),

                    // Alt oyuncu (seat 2)
                    PlayerCard(
                      player: _game.team1.player2,
                      team: _game.team1,
                      position: 2,
                      isLeading: _isPlayerLeading(_game.team1.player2),
                      isHigherScoreBetter: _game.isNormalOkey,
                      hideCiftliToggle: _game.isNormalOkey,
                      onTap: () => _openScoreDialog(_game.team1.player2),
                      onLongPress: () => _undoLastScore(_game.team1.player2),
                      onToggleCiftli: () => _toggleCiftli(_game.team1.player2),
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
            tooltip: Localization.t('game.history'),
            icon: const Icon(Icons.history_rounded),
            onPressed: _openHistory,
          ),
          const SizedBox(width: 6),
          IconButton.filledTonal(
            tooltip: Localization.t('game.stats'),
            icon: const Icon(Icons.bar_chart_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (ctx) => StatsScreen(game: _game)),
            ),
          ),
          if (!_game.isFinished) ...[
            const SizedBox(width: 6),
            IconButton.filledTonal(
              tooltip: Localization.t('game.end_game'),
              style: IconButton.styleFrom(
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.onErrorContainer,
              ),
              icon: const Icon(Icons.flag_rounded),
              onPressed: _endGame,
            ),
          ],
          const Spacer(),
          if (!_game.isFinished)
            GestureDetector(
              onLongPress: _game.currentRound > 1 ? _prevRound : null,
              child: FloatingActionButton.extended(
                elevation: 0,
                highlightElevation: 0,
                onPressed: _nextRound,
                icon: const Icon(Icons.skip_next_rounded),
                label: Text(Localization.t('game.next_round')),
              ),
            ),
        ],
      ),
    );
  }
}
