import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../theme/app_theme.dart';
import '../utils/text_utils.dart';

class PlayerCard extends StatelessWidget {
  final Player player;
  final Team team;
  final int position; // 0: üst, 1: sağ, 2: alt, 3: sol
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onToggleCiftli;
  final bool isHighlighted;
  final bool isLeading;
  final bool isTeamTwo;
  final bool isHigherScoreBetter;
  final bool hideCiftliToggle;
  final double? maxWidth;

  const PlayerCard({
    super.key,
    required this.player,
    required this.team,
    required this.position,
    required this.onTap,
    this.onLongPress,
    this.onToggleCiftli,
    this.isHighlighted = false,
    this.isLeading = false,
    this.isTeamTwo = false,
    this.isHigherScoreBetter = false,
    this.hideCiftliToggle = false,
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isVertical = position == 1 || position == 3;

    final Color cardColor;
    final Color titleColor;
    final Color subtitleColor;

    if (isHighlighted) {
      cardColor = colorScheme.primaryContainer;
      titleColor = colorScheme.onPrimaryContainer;
      subtitleColor = colorScheme.onPrimaryContainer.withValues(alpha: 0.72);
    } else if (isLeading) {
      cardColor = colorScheme.secondaryContainer;
      titleColor = colorScheme.onSecondaryContainer;
      subtitleColor = colorScheme.onSecondaryContainer.withValues(alpha: 0.72);
    } else {
      cardColor = colorScheme.surfaceContainerHigh;
      titleColor = colorScheme.onSurface;
      subtitleColor = colorScheme.onSurfaceVariant;
    }

    final minW = isVertical ? 84.0 : 122.0;
    final maxW = maxWidth ?? (isVertical ? 112.0 : 168.0);

    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minW,
        maxWidth: maxW < minW ? minW : maxW,
      ),
      child: Card.filled(
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isVertical ? 8 : 12,
              vertical: isVertical ? 10 : 9,
            ),
            child: isVertical
                ? _buildVerticalLayout(context, titleColor, subtitleColor)
                : _buildHorizontalLayout(context, titleColor, subtitleColor),
          ),
        ),
      ),
    );
  }

  Widget _buildHorizontalLayout(
    BuildContext context,
    Color titleColor,
    Color subtitleColor,
  ) {
    final showTeamName = team.name.isNotEmpty && team.name != player.name;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildAvatar(context, size: 32),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    player.name,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (showTeamName)
                    Text(
                      team.name,
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _buildScorePill(context, fontSize: 18, horizontalPad: 12),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _miniStat(
              Icons.emoji_events_outlined,
              '${player.winCount}',
              subtitleColor,
            ),
            const SizedBox(width: 6),
            _miniStat(
              Icons.warning_amber_rounded,
              '${player.penaltyCount}',
              subtitleColor,
            ),
            if (!hideCiftliToggle) ...[
              const SizedBox(width: 6),
              _buildCiftliToggle(context),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildVerticalLayout(
    BuildContext context,
    Color titleColor,
    Color subtitleColor,
  ) {
    final showTeamName = team.name.isNotEmpty && team.name != player.name;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildAvatar(context, size: 28),
        const SizedBox(height: 4),
        Text(
          player.name,
          style: TextStyle(
            color: titleColor,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        if (showTeamName) ...[
          const SizedBox(height: 1),
          Text(
            team.name,
            style: TextStyle(
              color: subtitleColor,
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 5),
        _buildScorePill(context, fontSize: 16, horizontalPad: 10),
        const SizedBox(height: 5),
        // Dar ekranda üç haneli sayaçlarla ×2 düğmesi yan yana sığmayabilir
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _miniStat(
                Icons.emoji_events_outlined,
                '${player.winCount}',
                subtitleColor,
              ),
              const SizedBox(width: 4),
              _miniStat(
                Icons.warning_amber_rounded,
                '${player.penaltyCount}',
                subtitleColor,
              ),
              if (!hideCiftliToggle) ...[
                const SizedBox(width: 4),
                _buildCiftliToggle(context, small: true),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScorePill(
    BuildContext context, {
    required double fontSize,
    required double horizontalPad,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final bgColor = scoreColors.containerForScore(
      player.totalScore,
      colorScheme,
      isHigherBetter: isHigherScoreBetter,
    );
    final fgColor = scoreColors.onContainerForScore(
      player.totalScore,
      colorScheme,
      isHigherBetter: isHigherScoreBetter,
    );

    return Container(
      padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: AnimatedSwitcher(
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
          '${player.totalScore}',
          key: ValueKey<int>(player.totalScore),
          style: TextStyle(
            color: fgColor,
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            fontFeatures: AppTheme.tabularFigures,
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(BuildContext context, {required double size}) {
    final colorScheme = Theme.of(context).colorScheme;
    final isAccented = isHighlighted || isLeading;
    final Color bgColor;
    final Color fgColor;

    if (isTeamTwo) {
      bgColor =
          isAccented ? colorScheme.tertiary : colorScheme.tertiaryContainer;
      fgColor =
          isAccented ? colorScheme.onTertiary : colorScheme.onTertiaryContainer;
    } else {
      bgColor = isAccented ? colorScheme.primary : colorScheme.primaryContainer;
      fgColor =
          isAccented ? colorScheme.onPrimary : colorScheme.onPrimaryContainer;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(size / 2.6),
      ),
      child: Center(
        child: Text(
          initialOf(player.name),
          style: TextStyle(
            color: fgColor,
            fontSize: size * 0.48,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _miniStat(IconData icon, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            fontFeatures: AppTheme.tabularFigures,
          ),
        ),
      ],
    );
  }

  Widget _buildCiftliToggle(BuildContext context, {bool small = false}) {
    final colorScheme = Theme.of(context).colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final isActive = player.isCiftliGidiyor;

    return Material(
      color: isActive
          ? scoreColors.warningContainer
          : colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onToggleCiftli,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 32, minHeight: 26),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: small ? 6 : 7,
                vertical: 3,
              ),
              child: Text(
                '×2',
                style: TextStyle(
                  color: isActive
                      ? scoreColors.onWarningContainer
                      : colorScheme.onSurfaceVariant,
                  fontSize: small ? 10 : 10.5,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
