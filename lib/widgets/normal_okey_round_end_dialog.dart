import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../services/localization_service.dart';
import '../theme/app_theme.dart';

/// Normal Okey tur sonu bitirme bottom sheet'i
class NormalOkeyRoundEndDialog extends StatefulWidget {
  final Game game;
  final String? initialWinnerId;

  const NormalOkeyRoundEndDialog({
    super.key,
    required this.game,
    this.initialWinnerId,
  });

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    required Game game,
    String? initialWinnerId,
  }) {
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (ctx) => NormalOkeyRoundEndDialog(
        game: game,
        initialWinnerId: initialWinnerId,
      ),
    );
  }

  @override
  State<NormalOkeyRoundEndDialog> createState() =>
      _NormalOkeyRoundEndDialogState();
}

class _NormalOkeyRoundEndDialogState extends State<NormalOkeyRoundEndDialog> {
  bool _noWinner = false;
  String? _winnerId;
  bool _isOkey = false;
  bool _isCift = false;

  @override
  void initState() {
    super.initState();
    _winnerId = widget.initialWinnerId;
  }

  int get _calculatedPoints {
    if (_isOkey && _isCift) {
      return 4;
    } else if (_isOkey || _isCift) {
      return 2;
    } else {
      return 1;
    }
  }

  ScoreType get _calculatedType {
    if (_isOkey && _isCift) {
      return ScoreType.normalOkeyCiftVeOkeyBitti;
    } else if (_isOkey) {
      return ScoreType.normalOkeyAtarakBitti;
    } else if (_isCift) {
      return ScoreType.normalOkeyCiftBitti;
    } else {
      return ScoreType.normalOkeyBitti;
    }
  }

  bool get _canSave {
    if (_noWinner) return true;
    return _winnerId != null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    final winner = _winnerId != null
        ? widget.game.allPlayers.firstWhere((p) => p.id == _winnerId)
        : null;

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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${Localization.t('normal_okey.title')} — ${Localization.t('game.round', args: [widget.game.currentRound])}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      Text(
                        Localization.t('game.end_game'),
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
            const SizedBox(height: 18),

            if (!_noWinner) ...[
              Text(
                Localization.t('game.who_finished'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.game.allPlayers.map((p) {
                  final isSelected = _winnerId == p.id;
                  return FilterChip(
                    selected: isSelected,
                    label: Text(p.name),
                    onSelected: (_) => setState(() => _winnerId = p.id),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              if (_winnerId != null) ...[
                Text(
                  Localization.t('normal_okey.finish_options'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterChip(
                      selected: _isOkey,
                      selectedColor: scoreColors.specialContainer,
                      checkmarkColor: scoreColors.onSpecialContainer,
                      label: Text(
                        '🃏 ${Localization.t('normal_okey.okey_finish')}',
                        style: TextStyle(
                          color: _isOkey
                              ? scoreColors.onSpecialContainer
                              : colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onSelected: (v) => setState(() => _isOkey = v),
                    ),
                    FilterChip(
                      selected: _isCift,
                      selectedColor: colorScheme.tertiaryContainer,
                      checkmarkColor: colorScheme.onTertiaryContainer,
                      label: Text(
                        '👥 ${Localization.t('normal_okey.cift_finish')}',
                        style: TextStyle(
                          color: _isCift
                              ? colorScheme.onTertiaryContainer
                              : colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onSelected: (v) => setState(() => _isCift = v),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Kazanılacak Puan Önizlemesi
                Card.filled(
                  color: colorScheme.primaryContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Center(
                            child: Text(
                              '+$_calculatedPoints',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: colorScheme.onPrimary,
                                fontWeight: FontWeight.w900,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                Localization.t(
                                  'normal_okey.points_preview',
                                  args: [
                                    winner?.name ?? '',
                                    '+$_calculatedPoints',
                                  ],
                                ),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _isOkey && _isCift
                                    ? Localization.t(
                                        'normal_okey.both_multiplier',
                                      )
                                    : _isOkey
                                        ? Localization.t(
                                            'normal_okey.okey_finish',
                                          )
                                        : _isCift
                                            ? Localization.t(
                                                'normal_okey.cift_finish',
                                              )
                                            : Localization.t(
                                                'normal_okey.base_point',
                                              ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onPrimaryContainer
                                      .withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ] else ...[
              Card.filled(
                color: scoreColors.warningContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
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
                          Localization.t('game.no_winner_desc_classic'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scoreColors.onWarningContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),

            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _canSave
                    ? () => Navigator.pop(context, {
                          'noWinner': _noWinner,
                          'winnerId': _winnerId,
                          'scoreType': _calculatedType,
                          'points': _calculatedPoints,
                        })
                    : null,
                child: Text(Localization.t('common.save')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
