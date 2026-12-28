import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../services/localization_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/text_utils.dart';

class ScoreHistoryScreen extends StatefulWidget {
  final Game game;

  const ScoreHistoryScreen({super.key, required this.game});

  @override
  State<ScoreHistoryScreen> createState() => _ScoreHistoryScreenState();
}

class _ScoreHistoryScreenState extends State<ScoreHistoryScreen> {
  void _deleteScore(Player player, ScoreEntry score) {
    if (widget.game.isFinished) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(Localization.t('game.finished')),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final colorScheme = Theme.of(context).colorScheme;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error),
        title: Text(Localization.t('history.delete_score')),
        content: Text(Localization.t('history.delete_score_confirm')),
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
                player.scores.removeWhere((s) => s.id == score.id);
              });
              StorageService.saveActiveGame(widget.game);
              Navigator.pop(ctx);
            },
            child: Text(Localization.t('common.delete')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final allScores = <MapEntry<Player, ScoreEntry>>[];
    for (final player in widget.game.allPlayers) {
      for (final score in player.scores) {
        allScores.add(MapEntry(player, score));
      }
    }
    allScores.sort((a, b) => b.value.timestamp.compareTo(a.value.timestamp));

    final roundGroups = <int, List<MapEntry<Player, ScoreEntry>>>{};
    for (final entry in allScores) {
      final round = entry.value.roundNumber;
      roundGroups.putIfAbsent(round, () => []);
      roundGroups[round]!.add(entry);
    }

    final sortedRounds = roundGroups.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.medium(
            title: Text(Localization.t('history.title')),
          ),
          if (allScores.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHigh,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.history_rounded,
                        size: 36,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      Localization.t('history.no_scores'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            if (!widget.game.isFinished)
              SliverToBoxAdapter(
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 14,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: colorScheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          Localization.t('history.hint'),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSecondaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              sliver: SliverList.builder(
                itemCount: sortedRounds.length,
                itemBuilder: (context, index) {
                  final round = sortedRounds[index];
                  final entries = roundGroups[round]!;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 10, top: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          Localization.t(
                            'history.round',
                            args: [round.toString()],
                          ),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                      ...entries.map(
                        (entry) => _buildScoreItem(
                          context,
                          entry.key,
                          entry.value,
                        ),
                      ),
                      if (index < sortedRounds.length - 1)
                        const Divider(height: 24),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScoreItem(
    BuildContext context,
    Player player,
    ScoreEntry score,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final pts = score.effectivePoints;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card.filled(
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onLongPress: () => _deleteScore(player, score),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: colorScheme.secondaryContainer,
                  foregroundColor: colorScheme.onSecondaryContainer,
                  child: Text(
                    initialOf(player.name),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        player.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${score.type.emoji} ${score.type.label}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (score.isCiftli)
                            _tag(
                              context,
                              Localization.t('history.badge_ciftli'),
                              scoreColors.warningContainer,
                              scoreColors.onWarningContainer,
                            ),
                          if (score.finishMultiplier > 1)
                            _tag(
                              context,
                              Localization.t(
                                'history.badge_finish',
                                args: [score.finishMultiplier],
                              ),
                              scoreColors.specialContainer,
                              scoreColors.onSpecialContainer,
                            ),
                          if (score.isCauserCiftli)
                            _tag(
                              context,
                              Localization.t('history.badge_causer_ciftli'),
                              scoreColors.warningContainer,
                              scoreColors.onWarningContainer,
                            ),
                        ],
                      ),
                      if (score.causedByPlayerId != null)
                        Builder(
                          builder: (ctx) {
                            final causedBy = widget.game.allPlayers
                                .where((p) => p.id == score.causedByPlayerId)
                                .firstOrNull;
                            if (causedBy == null) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                Localization.t(
                                  'history.round_caused_by',
                                  args: [causedBy.name],
                                ),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scoreColors.warning,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: scoreColors.containerForScore(
                      pts,
                      colorScheme,
                      isHigherBetter: widget.game.isNormalOkey,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${pts > 0 ? "+" : ""}$pts',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scoreColors.onContainerForScore(
                        pts,
                        colorScheme,
                        isHigherBetter: widget.game.isNormalOkey,
                      ),
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tag(BuildContext context, String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
