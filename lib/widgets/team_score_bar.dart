import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../theme/app_theme.dart';

class TeamScoreBar extends StatelessWidget {
  final Team team1;
  final Team team2;
  final bool isHigherBetter;

  const TeamScoreBar({
    super.key,
    required this.team1,
    required this.team2,
    this.isHigherBetter = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final team1Leading = isHigherBetter
        ? team1.totalScore > team2.totalScore
        : team1.totalScore < team2.totalScore;
    final team2Leading = isHigherBetter
        ? team2.totalScore > team1.totalScore
        : team2.totalScore < team1.totalScore;
    final diff = (team1.totalScore - team2.totalScore).abs();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card.filled(
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Expanded(
                child: _buildTeamTile(
                  context,
                  team: team1,
                  isLeading: team1Leading,
                  isLeft: true,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'VS',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    if (diff > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Δ $diff',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: _buildTeamTile(
                  context,
                  team: team2,
                  isLeading: team2Leading,
                  isLeft: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeamTile(
    BuildContext context, {
    required Team team,
    required bool isLeading,
    required bool isLeft,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    final bgColor = isLeading
        ? colorScheme.secondaryContainer
        : colorScheme.surfaceContainerHigh;
    final fgColor = isLeading
        ? colorScheme.onSecondaryContainer
        : colorScheme.onSurface;
    final subColor = isLeading
        ? colorScheme.onSecondaryContainer.withValues(alpha: 0.72)
        : colorScheme.onSurfaceVariant;
    final scoreColor = scoreColors.forScore(
      team.totalScore,
      colorScheme,
      isHigherBetter: isHigherBetter,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment:
            isLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment:
                isLeft ? MainAxisAlignment.start : MainAxisAlignment.end,
            children: [
              if (isLeft) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
              ],
              if (isLeading && isLeft)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: colorScheme.primary,
                    size: 15,
                  ),
                ),
              Flexible(
                child: Text(
                  team.name,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isLeading && !isLeft)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: colorScheme.tertiary,
                    size: 15,
                  ),
                ),
              if (!isLeft) ...[
                const SizedBox(width: 5),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: colorScheme.tertiary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.25),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: Text(
              '${team.totalScore}',
              key: ValueKey<int>(team.totalScore),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: scoreColor,
                fontWeight: FontWeight.w800,
                fontFeatures: AppTheme.tabularFigures,
                height: 1.15,
              ),
              textAlign: isLeft ? TextAlign.left : TextAlign.right,
            ),
          ),
          Text(
            '${team.player1.name} + ${team.player2.name}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: subColor,
              fontSize: 10,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: isLeft ? TextAlign.left : TextAlign.right,
          ),
        ],
      ),
    );
  }
}
