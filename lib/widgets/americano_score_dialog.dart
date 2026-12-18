import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/game_models.dart';
import '../services/localization_service.dart';
import '../theme/app_theme.dart';
import 'score_input_dialog.dart';

enum AmericanoFinishOption { normal, okey, wrong }

/// Americano tur sonu puan giriş bottom sheet'i.
class AmericanoRoundScoreDialog extends StatefulWidget {
  final Game game;
  final int roundNumber;
  final List<Player>? players;

  const AmericanoRoundScoreDialog({
    super.key,
    required this.game,
    required this.roundNumber,
    this.players,
  });

  static Future<List<MapEntry<String, List<ScoreEntry>>>?> show(
    BuildContext context, {
    required Game game,
    required int roundNumber,
    List<Player>? players,
  }) {
    return showModalBottomSheet<List<MapEntry<String, List<ScoreEntry>>>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (ctx) => AmericanoRoundScoreDialog(
        game: game,
        roundNumber: roundNumber,
        players: players,
      ),
    );
  }

  List<Player> get allPlayers => players ?? game.allPlayers;

  @override
  State<AmericanoRoundScoreDialog> createState() =>
      _AmericanoRoundScoreDialogState();
}

class _AmericanoRoundScoreDialogState extends State<AmericanoRoundScoreDialog> {
  bool _noWinner = false;
  String? _winnerId;
  AmericanoFinishOption _finishOption = AmericanoFinishOption.normal;
  final Map<String, TextEditingController> _cardControllers = {};
  final Map<String, bool> _islekFlags = {};
  final Map<String, bool> _hileFlags = {};
  final Map<String, bool> _okeyAttiFlags = {};
  final Map<String, bool> _yanlisElActiFlags = {};
  final Map<String, bool> _islekAtarakBittiFlags = {};

  @override
  void initState() {
    super.initState();
    _finishOption = AmericanoFinishOption.normal;
    for (final p in widget.allPlayers) {
      _cardControllers[p.id] = TextEditingController();
      _islekFlags[p.id] = false;
      _hileFlags[p.id] = false;
      _okeyAttiFlags[p.id] = false;
      _yanlisElActiFlags[p.id] = false;
      _islekAtarakBittiFlags[p.id] = false;
    }
  }

  bool _isTeammateOfWinner(Player p) {
    if (widget.game.isAmericanoSolo) return false;
    if (_noWinner || _winnerId == null) return false;
    if (_winnerId == p.id) return false;
    if (_finishOption == AmericanoFinishOption.wrong) return false;
    final winner = widget.allPlayers.firstWhere(
      (pl) => pl.id == _winnerId,
    );
    final winnerTeam = widget.game.getTeamForPlayer(winner);
    return winnerTeam.player1.id == p.id || winnerTeam.player2.id == p.id;
  }

  @override
  void dispose() {
    for (final c in _cardControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<MapEntry<String, List<ScoreEntry>>> _buildResults() {
    final now = DateTime.now();
    final results = <MapEntry<String, List<ScoreEntry>>>[];

    for (final p in widget.allPlayers) {
      final entries = <ScoreEntry>[];

      if (!_noWinner && p.id == _winnerId) {
        if (_finishOption == AmericanoFinishOption.wrong) {
          entries.add(ScoreEntry(
            id: '${now.millisecondsSinceEpoch}_${p.id}_wrong',
            type: ScoreType.americanoYanlisBitti,
            points: 100,
            timestamp: now,
            roundNumber: widget.roundNumber,
          ));
        } else if (_finishOption == AmericanoFinishOption.okey) {
          entries.add(ScoreEntry(
            id: '${now.millisecondsSinceEpoch}_${p.id}_win',
            type: ScoreType.americanoOkeyAtarakBitti,
            points: -100,
            timestamp: now,
            roundNumber: widget.roundNumber,
          ));
        } else {
          entries.add(ScoreEntry(
            id: '${now.millisecondsSinceEpoch}_${p.id}_win',
            type: ScoreType.americanoKazandi,
            points: -30,
            timestamp: now,
            roundNumber: widget.roundNumber,
          ));
        }
      } else if (!_noWinner && _isTeammateOfWinner(p)) {
        // Eşli oyunlarda takım arkadaşına elde kalan kart cezası yazılmaz.
      } else {
        final raw = int.tryParse(_cardControllers[p.id]?.text ?? '') ?? 0;
        if (raw > 0) {
          entries.add(ScoreEntry(
            id: '${now.millisecondsSinceEpoch}_${p.id}_cards',
            type: ScoreType.americanoEldeKalan,
            points: raw,
            timestamp: now,
            roundNumber: widget.roundNumber,
          ));
        }
      }

      if (_islekFlags[p.id] == true) {
        entries.add(ScoreEntry(
          id: '${now.millisecondsSinceEpoch}_${p.id}_islek',
          type: ScoreType.americanoIslek,
          points: 50,
          timestamp: now,
          roundNumber: widget.roundNumber,
        ));
      }
      if (_hileFlags[p.id] == true) {
        entries.add(ScoreEntry(
          id: '${now.millisecondsSinceEpoch}_${p.id}_hile',
          type: ScoreType.americanoHile,
          points: 50,
          timestamp: now,
          roundNumber: widget.roundNumber,
        ));
      }
      if (_okeyAttiFlags[p.id] == true) {
        entries.add(ScoreEntry(
          id: '${now.millisecondsSinceEpoch}_${p.id}_okey_atti',
          type: ScoreType.americanoOkeyAtti,
          points: 50,
          timestamp: now,
          roundNumber: widget.roundNumber,
        ));
      }
      if (_yanlisElActiFlags[p.id] == true) {
        entries.add(ScoreEntry(
          id: '${now.millisecondsSinceEpoch}_${p.id}_yanlis_el',
          type: ScoreType.americanoYanlisElActi,
          points: 50,
          timestamp: now,
          roundNumber: widget.roundNumber,
        ));
      }
      if (_islekAtarakBittiFlags[p.id] == true) {
        entries.add(ScoreEntry(
          id: '${now.millisecondsSinceEpoch}_${p.id}_islek_atarak',
          type: ScoreType.americanoIslekAtarakBitti,
          points: 100,
          timestamp: now,
          roundNumber: widget.roundNumber,
        ));
      }

      results.add(MapEntry(p.id, entries));
    }
    return results;
  }

  bool get _canSave {
    if (_noWinner) return true;
    if (_winnerId == null) return false;
    for (final p in widget.allPlayers) {
      if (p.id == _winnerId) continue;
      if (_isTeammateOfWinner(p)) continue;
      final text = _cardControllers[p.id]?.text ?? '';
      if (text.isEmpty) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          children: [
            // Başlık
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: colorScheme.onPrimaryContainer,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Localization.t(
                          'americano.round_end_title',
                          args: [widget.roundNumber],
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      Text(
                        '${Localization.t('americano.round_rule')}: '
                        '${AmericanoRound.forRound(widget.roundNumber)?.title ?? ''}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Biri Bitirdi / Kimse Bitmedi
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment<bool>(
                  value: false,
                  icon: const Icon(Icons.emoji_events_outlined, size: 18),
                  label: Text(Localization.t('game.round_winner_mode')),
                ),
                ButtonSegment<bool>(
                  value: true,
                  icon: const Icon(Icons.block_rounded, size: 18),
                  label: Text(Localization.t('game.round_no_winner_mode')),
                ),
              ],
              selected: {_noWinner},
              onSelectionChanged: (selection) {
                setState(() {
                  _noWinner = selection.first;
                  if (_noWinner) _winnerId = null;
                });
              },
            ),
            const SizedBox(height: 16),

            if (!_noWinner) ...[
              Text(
                Localization.t('americano.who_finished'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.allPlayers.map((p) {
                  final isSelected = _winnerId == p.id;
                  return FilterChip(
                    selected: isSelected,
                    label: Text(p.name),
                    onSelected: (_) => setState(() {
                      _winnerId = p.id;
                      _cardControllers[p.id]?.clear();
                      for (final pl in widget.allPlayers) {
                        if (_isTeammateOfWinner(pl)) {
                          _cardControllers[pl.id]?.clear();
                        }
                      }
                    }),
                  );
                }).toList(),
              ),
              if (_winnerId != null) ...[
                const SizedBox(height: 12),
                SegmentedButton<AmericanoFinishOption>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment<AmericanoFinishOption>(
                      value: AmericanoFinishOption.normal,
                      label: Text(
                        Localization.t('americano.finish_normal'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment<AmericanoFinishOption>(
                      value: AmericanoFinishOption.okey,
                      label: Text(
                        Localization.t('americano.finish_okey'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment<AmericanoFinishOption>(
                      value: AmericanoFinishOption.wrong,
                      label: Text(
                        Localization.t('americano.finish_wrong'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  selected: {_finishOption},
                  onSelectionChanged: (selection) {
                    setState(() => _finishOption = selection.first);
                  },
                ),
              ],
              const SizedBox(height: 16),
            ],

            const Divider(),
            const SizedBox(height: 10),

            Text(
              Localization.t('americano.remaining_cards'),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              Localization.t('americano.joker_info'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
            const SizedBox(height: 12),

            ...widget.allPlayers.map((p) => _buildPlayerRow(context, p)),
            const SizedBox(height: 16),

            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _canSave
                    ? () => Navigator.pop(context, _buildResults())
                    : null,
                child: Text(Localization.t('americano.save_round')),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPlayerRow(BuildContext context, Player player) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    final isWinner = !_noWinner && _winnerId == player.id;
    final isTeammate = _isTeammateOfWinner(player);

    final cardColor = isWinner
        ? colorScheme.primaryContainer
        : isTeammate
            ? scoreColors.goodContainer
            : colorScheme.surfaceContainerHigh;
    final fgColor = isWinner
        ? colorScheme.onPrimaryContainer
        : isTeammate
            ? scoreColors.onGoodContainer
            : colorScheme.onSurface;

    Color finishBadgeBg = scoreColors.goodContainer;
    Color finishBadgeFg = scoreColors.onGoodContainer;
    String finishBadgeText = Localization.t(
      'americano.points_value',
      args: [-30],
    );
    if (_finishOption == AmericanoFinishOption.wrong) {
      finishBadgeBg = colorScheme.errorContainer;
      finishBadgeFg = colorScheme.onErrorContainer;
      finishBadgeText = Localization.t(
        'americano.points_value',
        args: ['+100'],
      );
    } else if (_finishOption == AmericanoFinishOption.okey) {
      finishBadgeBg = scoreColors.specialContainer;
      finishBadgeFg = scoreColors.onSpecialContainer;
      finishBadgeText = Localization.t(
        'americano.points_value',
        args: [-100],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card.filled(
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    isWinner
                        ? (_finishOption == AmericanoFinishOption.wrong
                            ? '❌ '
                            : _finishOption == AmericanoFinishOption.okey
                                ? '🃏🏆 '
                                : '🏆 ')
                        : isTeammate
                            ? '🤝 '
                            : '🃏 ',
                    style: const TextStyle(fontSize: 16),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            player.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: fgColor,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isWinner) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: finishBadgeBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              finishBadgeText,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: finishBadgeFg,
                                fontWeight: FontWeight.w700,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ),
                        ],
                        if (isTeammate) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scoreColors.good.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              Localization.t('americano.teammate_badge'),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scoreColors.onGoodContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Text(
                    Localization.t(
                      'americano.points_value',
                      args: [player.totalScore],
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: player.totalScore > 200
                          ? scoreColors.penalty
                          : fgColor.withValues(alpha: 0.72),
                      fontWeight: FontWeight.w600,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
              if (isTeammate) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: scoreColors.good.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          Localization.t('americano.teammate_no_penalty'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scoreColors.onGoodContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        Localization.t('americano.points_value', args: [0]),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scoreColors.onGoodContainer,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (!isWinner) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _cardControllers[player.id],
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: Localization.t('americano.remaining_cards_hint'),
                    helperText: Localization.t('americano.okey_hand_helper'),
                    helperMaxLines: 2,
                    suffixText: Localization.t('common.points_unit'),
                    suffixIcon: IconButton(
                      tooltip: Localization.t('game.calc_method_calculator'),
                      icon: const Icon(Icons.calculate_outlined),
                      onPressed: () async {
                        final total = await CalculatorDialog.show(
                          context,
                          title:
                              '${player.name} — ${Localization.t('game.calc_title')}',
                          isAmericano: true,
                        );
                        if (total != null && mounted) {
                          setState(() {
                            _cardControllers[player.id]?.text = '$total';
                          });
                        }
                      },
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _penaltyChip(
                    context,
                    label: '🎯 ${Localization.t('americano.islek')}',
                    isSelected: _islekFlags[player.id] ?? false,
                    onSelected: (v) =>
                        setState(() => _islekFlags[player.id] = v),
                  ),
                  _penaltyChip(
                    context,
                    label: '🚫 ${Localization.t('americano.hile')}',
                    isSelected: _hileFlags[player.id] ?? false,
                    onSelected: (v) =>
                        setState(() => _hileFlags[player.id] = v),
                  ),
                  _penaltyChip(
                    context,
                    label: '🃏 ${Localization.t('americano.okey_atti')}',
                    isSelected: _okeyAttiFlags[player.id] ?? false,
                    onSelected: (v) =>
                        setState(() => _okeyAttiFlags[player.id] = v),
                  ),
                  _penaltyChip(
                    context,
                    label: '❌ ${Localization.t('americano.yanlis_el_acti')}',
                    isSelected: _yanlisElActiFlags[player.id] ?? false,
                    onSelected: (v) =>
                        setState(() => _yanlisElActiFlags[player.id] = v),
                  ),
                  _penaltyChip(
                    context,
                    label:
                        '🏁 ${Localization.t('americano.islek_atarak_bitti')}',
                    isSelected: _islekAtarakBittiFlags[player.id] ?? false,
                    onSelected: (v) =>
                        setState(() => _islekAtarakBittiFlags[player.id] = v),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _penaltyChip(
    BuildContext context, {
    required String label,
    required bool isSelected,
    required ValueChanged<bool> onSelected,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return FilterChip(
      selected: isSelected,
      selectedColor: colorScheme.errorContainer,
      checkmarkColor: colorScheme.onErrorContainer,
      label: Text(
        label,
        style: TextStyle(
          color: isSelected
              ? colorScheme.onErrorContainer
              : colorScheme.onSurfaceVariant,
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      visualDensity: VisualDensity.compact,
      onSelected: onSelected,
    );
  }
}
