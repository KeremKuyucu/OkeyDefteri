import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../services/localization_service.dart';
import '../theme/app_theme.dart';
import '../utils/text_utils.dart';

/// Paylaşım için render edilen Material 3 oyun sonuç kartı.
class GameShareCard extends StatelessWidget {
  final Game game;

  const GameShareCard({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // Süren oyunda önde olan henüz kazanmış değildir
    final winTeam = game.isFinished && !game.isAmericanoSolo
        ? game.leadingTeam
        : null;
    final winPlayer = game.isFinished && game.isAmericanoSolo
        ? game.leadingPlayer
        : null;
    final duration = game.endedAt != null
        ? game.endedAt!.difference(game.createdAt)
        : DateTime.now().difference(game.createdAt);

    return Container(
      width: 400,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, game),
          if (winTeam != null || winPlayer != null) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: _buildWinnerBanner(context, winTeam, winPlayer),
            ),
          ],
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: game.isAmericanoSolo
                ? _buildSoloScores(context, game)
                : _buildTeamScores(context, game),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: _buildMatchSummaryBar(context, game),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: _buildSectionTitle(
              context,
              Localization.t('stats.detailed_score_breakdown'),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: _buildDetailedBreakdown(context, game),
          ),
          const SizedBox(height: 12),
          _buildFooter(context, game, duration),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Game game) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final modeLabel = game.isAmericano
        ? '🃏 ${Localization.t('game_modes.americano')}'
        : game.isNormalOkey
            ? '🎴 ${Localization.t('game_modes.normal_okey')}'
            : '🀄 ${Localization.t('game_modes.okey_101')}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: colorScheme.primaryContainer,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colorScheme.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.style_rounded,
              color: colorScheme.onPrimary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                Localization.t('app.name'),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                modeLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color:
                      colorScheme.onPrimaryContainer.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: colorScheme.onPrimaryContainer.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              Localization.t(
                'past_games.round',
                args: [game.currentRound.toString()],
              ),
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWinnerBanner(
    BuildContext context,
    Team? winTeam,
    Player? winPlayer,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final name = winTeam?.name ?? winPlayer?.name ?? '';
    final subText = winTeam != null
        ? '${winTeam.player1.name} & ${winTeam.player2.name}'
        : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.emoji_events_rounded,
            color: colorScheme.onSecondaryContainer,
            size: 20,
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                Localization.t('game_share.winner', args: [name]),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSecondaryContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (subText != null)
                Text(
                  subText,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSecondaryContainer
                        .withValues(alpha: 0.8),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTeamScores(BuildContext context, Game game) {
    final colorScheme = Theme.of(context).colorScheme;
    final winTeam = game.leadingTeam;
    final isTeam1Win = winTeam?.id == game.team1.id;
    final isTeam2Win = winTeam?.id == game.team2.id;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTeamCard(
              context,
              game.team1,
              isTeam1Win,
              isHigherBetter: game.isNormalOkey,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'VS',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
          ),
          Expanded(
            child: _buildTeamCard(
              context,
              game.team2,
              isTeam2Win,
              isHigherBetter: game.isNormalOkey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamCard(
    BuildContext context,
    Team team,
    bool isWinner, {
    required bool isHigherBetter,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final score = team.totalScore;
    final winCount = team.player1.winCount + team.player2.winCount;
    final penaltyCount = team.player1.penaltyCount + team.player2.penaltyCount;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: isWinner
            ? colorScheme.secondaryContainer
            : colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isWinner)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: colorScheme.primary,
                    size: 14,
                  ),
                ),
              Flexible(
                child: Text(
                  team.name,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: isWinner
                        ? colorScheme.onSecondaryContainer
                        : colorScheme.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${team.player1.name} & ${team.player2.name}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: isWinner
                  ? colorScheme.onSecondaryContainer.withValues(alpha: 0.72)
                  : colorScheme.onSurfaceVariant,
              fontSize: 10,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            '$score',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: scoreColors.forScore(
                score,
                colorScheme,
                isHigherBetter: isHigherBetter,
              ),
              fontWeight: FontWeight.w900,
              fontFeatures: AppTheme.tabularFigures,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '🏆 $winCount',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '⚠️ $penaltyCount',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scoreColors.penalty,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSoloScores(BuildContext context, Game game) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final sorted = List<Player>.from(game.allPlayers)
      ..sort((a, b) => a.totalScore.compareTo(b.totalScore));
    final medals = ['🥇', '🥈', '🥉', '4️⃣'];

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: sorted.asMap().entries.map((e) {
          final index = e.key;
          final player = e.value;
          final rank = game.rankOf(player);
          final isFirst = rank == 0;
          final score = player.totalScore;

          return Container(
            margin: EdgeInsets.only(bottom: index < 3 ? 6 : 0),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isFirst
                  ? colorScheme.secondaryContainer
                  : colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Text(medals[rank], style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    player.name,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: isFirst
                          ? colorScheme.onSecondaryContainer
                          : colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${player.winCount}${Localization.t('game_share.win_abbr')} • ${player.penaltyCount}${Localization.t('game_share.penalty_abbr')}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '$score',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: scoreColors.forScore(score, colorScheme),
                    fontWeight: FontWeight.w900,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMatchSummaryBar(BuildContext context, Game game) {
    final colorScheme = Theme.of(context).colorScheme;
    final totalWins = game.allPlayers.fold(0, (sum, p) => sum + p.winCount);
    final totalPenalties =
        game.allPlayers.fold(0, (sum, p) => sum + p.penaltyCount);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildMiniStat(
              context,
              '🏆 ${Localization.t('game_share.total_finishes')}',
              '$totalWins',
            ),
          ),
          Container(width: 1, height: 24, color: colorScheme.outlineVariant),
          Expanded(
            child: _buildMiniStat(
              context,
              '⚠️ ${Localization.t('game_share.total_penalties')}',
              '$totalPenalties',
            ),
          ),
          Container(width: 1, height: 24, color: colorScheme.outlineVariant),
          Expanded(
            child: _buildMiniStat(
              context,
              '🎯 ${Localization.t('game_share.round_count')}',
              '${game.currentRound}',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            fontFeatures: AppTheme.tabularFigures,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: colorScheme.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.labelLarge?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailedBreakdown(BuildContext context, Game game) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final players = game.allPlayers;

    return Column(
      children: players.map((player) {
        final breakdown = player.scoreBreakdown;
        final score = player.totalScore;
        final team = game.getTeamForPlayer(player);

        return Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: colorScheme.primaryContainer,
                    foregroundColor: colorScheme.onPrimaryContainer,
                    child: Text(
                      initialOf(player.name),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          player.name,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (!game.isAmericanoSolo)
                          Text(
                            team.name,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 9.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: scoreColors.containerForScore(
                        score,
                        colorScheme,
                        isHigherBetter: game.isNormalOkey,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${score > 0 ? "+" : ""}$score',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scoreColors.onContainerForScore(
                          score,
                          colorScheme,
                          isHigherBetter: game.isNormalOkey,
                        ),
                        fontWeight: FontWeight.w900,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
              if (breakdown.isEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  Localization.t('stats.no_scores'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ] else ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: breakdown.entries.map((e) {
                      final type = e.key;
                      final total = e.value;
                      final count =
                          player.scores.where((s) => s.type == type).length;

                      final causerCounts = <String, int>{};
                      if (type.hasCausedBy) {
                        for (final s
                            in player.scores.where((s) => s.type == type)) {
                          if (s.causedByPlayerId != null) {
                            try {
                              final causer = game.allPlayers.firstWhere(
                                (p) => p.id == s.causedByPlayerId,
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
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Text(
                              type.emoji,
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      '${type.label}${count > 1 ? " (×$count)" : ""}',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                        color: colorScheme.onSurface,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (causerCounts.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 4),
                                      child: Text(
                                        '(${causerCounts.entries.map((c) => '${c.key}: ${c.value}x').join(', ')})',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                          fontSize: 9.5,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              '${total > 0 ? "+" : ""}$total',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scoreColors.forScore(
                                  total,
                                  colorScheme,
                                  isHigherBetter: game.isNormalOkey,
                                ),
                                fontWeight: FontWeight.w800,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFooter(BuildContext context, Game game, Duration duration) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final durationStr = hours > 0
        ? Localization.t(
            'past_games.hour_minute',
            args: [hours.toString(), minutes.toString()],
          )
        : Localization.t('past_games.minute', args: [minutes.toString()]);

    final dateStr = game.endedAt != null
        ? _formatDate(game.endedAt!)
        : _formatDate(game.createdAt);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      color: colorScheme.surfaceContainerHigh,
      child: Row(
        children: [
          Icon(
            Icons.calendar_today_rounded,
            color: colorScheme.onSurfaceVariant,
            size: 12,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              dateStr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 10,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Icon(
            Icons.timer_outlined,
            color: colorScheme.onSurfaceVariant,
            size: 12,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              durationStr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 10,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            Localization.t('app.name'),
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.primary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}
