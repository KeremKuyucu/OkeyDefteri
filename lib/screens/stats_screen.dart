import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../services/localization_service.dart';
import '../theme/app_theme.dart';
import '../utils/text_utils.dart';
import '../widgets/score_trend_chart.dart';

class StatsScreen extends StatelessWidget {
  final Game game;

  const StatsScreen({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    final players = game.allPlayers;
    final sortedPlayers = List<Player>.from(players)
      ..sort((a, b) => game.isNormalOkey
          ? b.totalScore.compareTo(a.totalScore)
          : a.totalScore.compareTo(b.totalScore));

    final hasAnyScore = players.any((p) => p.scores.isNotEmpty);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.medium(
            title: Text(Localization.t('stats.title')),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (!game.isAmericanoSolo) ...[
                  _buildSectionTitle(
                    context,
                    Localization.t('stats.team_comparison'),
                  ),
                  const SizedBox(height: 10),
                  _buildTeamComparison(context),
                  const SizedBox(height: 24),
                ],
                if (hasAnyScore) ...[
                  _buildSectionTitle(
                    context,
                    Localization.t('stats.score_trend'),
                  ),
                  const SizedBox(height: 10),
                  ScoreTrendChart(game: game),
                  const SizedBox(height: 24),
                ],
                _buildSectionTitle(context, Localization.t('stats.per_player')),
                const SizedBox(height: 10),
                ...sortedPlayers
                    .asMap()
                    .entries
                    .map((e) => _buildPlayerRankCard(context, e.key, e.value)),
                const SizedBox(height: 24),
                _buildSectionTitle(
                  context,
                  Localization.t('stats.detailed_score_breakdown'),
                ),
                const SizedBox(height: 10),
                ...players.map((p) => _buildPlayerBreakdown(context, p)),
                const SizedBox(height: 24),
                _buildSectionTitle(
                  context,
                  Localization.t('stats.error_analysis'),
                ),
                const SizedBox(height: 10),
                _buildErrorAnalysis(context),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: colorScheme.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildTeamComparison(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final team1Score = game.team1.totalScore;
    final team2Score = game.team2.totalScore;
    final maxAbsScore = [team1Score.abs(), team2Score.abs(), 1]
        .reduce((a, b) => a > b ? a : b);
    final team1Leading = game.isNormalOkey
        ? team1Score > team2Score
        : team1Score < team2Score;
    final team2Leading = game.isNormalOkey
        ? team2Score > team1Score
        : team2Score < team1Score;

    return Card.filled(
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildTeamBar(
              context,
              game.team1,
              team1Score,
              maxAbsScore,
              team1Leading,
            ),
            const SizedBox(height: 16),
            _buildTeamBar(
              context,
              game.team2,
              team2Score,
              maxAbsScore,
              team2Leading,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamBar(
    BuildContext context,
    Team team,
    int score,
    int maxScore,
    bool isLeading,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final barWidth = maxScore > 0 ? (score.abs() / maxScore) : 0.0;
    final scoreColor = scoreColors.forScore(
      score,
      colorScheme,
      isHigherBetter: game.isNormalOkey,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  if (isLeading)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(
                        Icons.emoji_events_rounded,
                        color: colorScheme.primary,
                        size: 18,
                      ),
                    ),
                  Flexible(
                    child: Text(
                      team.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: isLeading
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$score',
              style: theme.textTheme.titleLarge?.copyWith(
                color: scoreColor,
                fontWeight: FontWeight.w800,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: barWidth.clamp(0.0, 1.0),
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${team.player1.name} (${team.player1.totalScore}) + ${team.player2.name} (${team.player2.totalScore})',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontFeatures: AppTheme.tabularFigures,
          ),
        ),
      ],
    );
  }

  Widget _buildPlayerRankCard(BuildContext context, int rank, Player player) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final medals = ['🥇', '🥈', '🥉', '4️⃣'];
    final isFirst = rank == 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card.filled(
        color: isFirst
            ? colorScheme.secondaryContainer
            : colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Text(medals[rank], style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: isFirst
                            ? colorScheme.onSecondaryContainer
                            : colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${player.winCount} ${Localization.t('stats.wins')} • ${player.penaltyCount} ${Localization.t('stats.penalties')}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isFirst
                            ? colorScheme.onSecondaryContainer
                                .withValues(alpha: 0.78)
                            : colorScheme.onSurfaceVariant,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: scoreColors.containerForScore(
                    player.totalScore,
                    colorScheme,
                    isHigherBetter: game.isNormalOkey,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${player.totalScore}',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: scoreColors.onContainerForScore(
                      player.totalScore,
                      colorScheme,
                      isHigherBetter: game.isNormalOkey,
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
    );
  }

  Widget _buildPlayerBreakdown(BuildContext context, Player player) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final breakdown = player.scoreBreakdown;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card.filled(
        color: colorScheme.surfaceContainerLow,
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
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: colorScheme.primaryContainer,
                    foregroundColor: colorScheme.onPrimaryContainer,
                    child: Text(
                      initialOf(player.name),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      player.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${Localization.t('stats.total')}: ${player.totalScore}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scoreColors.forScore(
                        player.totalScore,
                        colorScheme,
                        isHigherBetter: game.isNormalOkey,
                      ),
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (breakdown.isEmpty)
                Text(
                  Localization.t('stats.no_scores'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                )
              else
                ...breakdown.entries.map((e) {
                  final type = e.key;
                  final total = e.value;
                  final count =
                      player.scores.where((s) => s.type == type).length;

                  final causerCounts = <String, int>{};
                  if (type.hasCausedBy) {
                    for (final score
                        in player.scores.where((s) => s.type == type)) {
                      if (score.causedByPlayerId != null) {
                        try {
                          final causer = game.allPlayers.firstWhere(
                            (p) => p.id == score.causedByPlayerId,
                          );
                          if (causer.id != player.id) {
                            causerCounts[causer.name] =
                                (causerCounts[causer.name] ?? 0) + 1;
                          }
                        } catch (_) {}
                      }
                    }
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${type.emoji} ',
                              style: const TextStyle(fontSize: 14),
                            ),
                            Expanded(
                              child: Text(
                                '${type.label} (×$count)',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                            Text(
                              '${total > 0 ? "+" : ""}$total',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: scoreColors.forScore(
                                  total,
                                  colorScheme,
                                  isHigherBetter: game.isNormalOkey,
                                ),
                                fontWeight: FontWeight.w700,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                        if (causerCounts.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(left: 24, top: 2),
                            child: Text(
                              causerCounts.entries
                                  .map((c) => '${c.key}: ${c.value}x')
                                  .join(' • '),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorAnalysis(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    final errorTypes = game.isAmericano
        ? const [
            ScoreType.americanoIslek,
            ScoreType.americanoHile,
            ScoreType.americanoOkeyAtti,
            ScoreType.americanoYanlisElActi,
            ScoreType.americanoIslekAtarakBitti,
            ScoreType.americanoYanlisBitti,
          ]
        : const [
            ScoreType.islekAtti,
            ScoreType.okeyAtti,
            ScoreType.okeyiniAldilar,
            ScoreType.yanlisElActi,
            ScoreType.acamadi,
          ];

    return Card.filled(
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    Localization.t('stats.error_type'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ...game.allPlayers.map(
                  (p) => Expanded(
                    flex: 2,
                    child: Text(
                      p.name,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 16),
            ...errorTypes.map((type) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        '${type.emoji} ${type.label}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    ...game.allPlayers.map((p) {
                      final count =
                          p.scores.where((s) => s.type == type).length;
                      return Expanded(
                        flex: 2,
                        child: Text(
                          count > 0 ? '$count' : '-',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: count > 0
                                ? scoreColors.penalty
                                : colorScheme.onSurfaceVariant,
                            fontWeight:
                                count > 0 ? FontWeight.w700 : FontWeight.w400,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      );
                    }),
                  ],
                ),
              );
            }),
            const Divider(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    Localization.t('stats.win_with_emoji'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ...game.allPlayers.map(
                  (p) => Expanded(
                    flex: 2,
                    child: Text(
                      '${p.winCount}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: p.winCount > 0
                            ? scoreColors.good
                            : colorScheme.onSurfaceVariant,
                        fontWeight:
                            p.winCount > 0 ? FontWeight.w700 : FontWeight.w400,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
