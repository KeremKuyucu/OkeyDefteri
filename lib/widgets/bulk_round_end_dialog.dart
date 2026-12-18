import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/game_models.dart';
import '../services/localization_service.dart';
import '../theme/app_theme.dart';
import 'score_input_dialog.dart';

/// Toplu tur sonu puan giriş bottom sheet'i
class BulkRoundEndDialog extends StatefulWidget {
  final Game game;

  const BulkRoundEndDialog({super.key, required this.game});

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    required Game game,
  }) {
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (ctx) => BulkRoundEndDialog(game: game),
    );
  }

  @override
  State<BulkRoundEndDialog> createState() => _BulkRoundEndDialogState();
}

class _BulkRoundEndDialogState extends State<BulkRoundEndDialog> {
  bool _noWinner = false;
  String? _winnerId;
  ScoreType _finishType = ScoreType.normalBitti;
  final Map<String, TextEditingController> _controllers = {};

  static const _finishTypes = [
    ScoreType.normalBitti,
    ScoreType.eldenBitti,
    ScoreType.okeyAtarakBitti,
    ScoreType.okeyAtarakEldenBitti,
  ];

  @override
  void initState() {
    super.initState();
    for (final p in widget.game.allPlayers) {
      _controllers[p.id] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool _isTeammateOfWinner(Player p) {
    if (_noWinner || _winnerId == null) return false;
    if (_winnerId == p.id) return false;
    final winner = widget.game.allPlayers.firstWhere(
      (pl) => pl.id == _winnerId,
    );
    final winnerTeam = widget.game.getTeamForPlayer(winner);
    return winnerTeam.player1.id == p.id || winnerTeam.player2.id == p.id;
  }

  bool get _canSave {
    if (_noWinner) return true;
    if (_winnerId == null) return false;
    for (final p in widget.game.allPlayers) {
      if (p.id == _winnerId) continue;
      if (_isTeammateOfWinner(p)) continue;
      final text = _controllers[p.id]?.text ?? '';
      if (text.isEmpty) return false;
    }
    return true;
  }

  void _submit() {
    if (_noWinner) {
      final scores = <String, int>{};
      for (final p in widget.game.allPlayers) {
        scores[p.id] = int.tryParse(_controllers[p.id]?.text ?? '') ?? 0;
      }
      Navigator.pop(context, {
        'noWinner': true,
        'scores': scores,
      });
    } else {
      final scores = <String, int>{};
      for (final p in widget.game.allPlayers) {
        if (p.id == _winnerId) continue;
        if (_isTeammateOfWinner(p)) {
          scores[p.id] = 0;
        } else {
          scores[p.id] = int.tryParse(_controllers[p.id]?.text ?? '') ?? 0;
        }
      }
      Navigator.pop(context, {
        'noWinner': false,
        'winnerId': _winnerId,
        'finishType': _finishType,
        'scores': scores,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final finishPoints = widget.game.rules.getPointsFor(_finishType);
    final cantOpenPoints = widget.game.rules.cantOpenPoints;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    Icons.style_rounded,
                    color: colorScheme.onPrimaryContainer,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${Localization.t('game.round', args: [widget.game.currentRound])} — ${Localization.t('game.end_game')}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 14),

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
                Localization.t('game.how_finished'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _finishTypes.map((type) {
                  final selected = _finishType == type;
                  final points = widget.game.rules.getPointsFor(type);
                  return FilterChip(
                    selected: selected,
                    label: Text(
                      '${type.emoji} ${type.label} ($points)',
                      style: const TextStyle(
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    onSelected: (_) => setState(() => _finishType = type),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text(
                Localization.t('game.who_finished'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
            ] else ...[
              Card.filled(
                color: scoreColors.warningContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: scoreColors.onWarningContainer,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          Localization.t('game.no_winner_desc'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scoreColors.onWarningContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Oyuncular Listesi
            ...widget.game.allPlayers.map((p) {
              final isWinner = !_noWinner && _winnerId == p.id;
              final isTeammate = !_noWinner && _isTeammateOfWinner(p);

              final cardColor = isWinner
                  ? colorScheme.primaryContainer
                  : isTeammate
                      ? scoreColors.goodContainer
                      : colorScheme.surfaceContainerHigh;
              final titleColor = isWinner
                  ? colorScheme.onPrimaryContainer
                  : isTeammate
                      ? scoreColors.onGoodContainer
                      : colorScheme.onSurface;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card.filled(
                  color: cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: !_noWinner
                        ? () => setState(() => _winnerId = p.id)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: isWinner
                                ? colorScheme.primary
                                : colorScheme.surfaceContainerHighest,
                            foregroundColor: isWinner
                                ? colorScheme.onPrimary
                                : colorScheme.onSurfaceVariant,
                            child: isWinner
                                ? const Icon(Icons.emoji_events_rounded, size: 18)
                                : Text(
                                    p.name.isNotEmpty
                                        ? p.name[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: titleColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (p.isCiftliGidiyor) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scoreColors.warningContainer,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '×2',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: scoreColors.onWarningContainer,
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: AppTheme.tabularFigures,
                                      ),
                                    ),
                                  ),
                                ],
                                if (isTeammate) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scoreColors.good
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      Localization.t('game.teammate_badge'),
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
                          if (isWinner)
                            Text(
                              '$finishPoints',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w800,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            )
                          else if (isTeammate)
                            Container(
                              width: 72,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: scoreColors.good.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  '0',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: scoreColors.onGoodContainer,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ),
                            )
                          else ...[
                            if (_noWinner)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: FilledButton.tonal(
                                  onPressed: () {
                                    setState(() {
                                      _controllers[p.id]?.text =
                                          '$cantOpenPoints';
                                    });
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: colorScheme.errorContainer,
                                    foregroundColor:
                                        colorScheme.onErrorContainer,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    '$cantOpenPoints',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                                  ),
                                ),
                              ),
                            SizedBox(
                              width: 76,
                              child: TextField(
                                controller: _controllers[p.id],
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                                decoration: const InputDecoration(
                                  hintText: '0',
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 10,
                                  ),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton.filledTonal(
                              tooltip:
                                  Localization.t('game.calc_method_calculator'),
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.calculate_outlined,
                                size: 20,
                              ),
                              onPressed: () async {
                                final total = await CalculatorDialog.show(
                                  context,
                                  title:
                                      '${p.name} — ${Localization.t('game.calc_title')}',
                                  cantOpenPoints: cantOpenPoints,
                                );
                                if (total != null && mounted) {
                                  setState(() {
                                    _controllers[p.id]?.text = '$total';
                                  });
                                }
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),

            // Kaydet butonu
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _canSave ? _submit : null,
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: Text(Localization.t('common.save')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
