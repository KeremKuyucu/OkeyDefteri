import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../services/auth_service.dart';
import '../services/cloud_service.dart';
import '../services/localization_service.dart';
import '../services/share_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/game_share_card.dart';
import 'americano_game_screen.dart';
import 'game_screen.dart';

class PastGamesScreen extends StatefulWidget {
  const PastGamesScreen({super.key});

  @override
  State<PastGamesScreen> createState() => _PastGamesScreenState();
}

class _PastGamesScreenState extends State<PastGamesScreen> {
  List<Game> _games = [];
  bool _loading = true;
  final Set<String> _expandedGameIds = {};

  @override
  void initState() {
    super.initState();
    _loadGames();
  }

  Future<void> _loadGames() async {
    final games = await StorageService.getSavedGames();
    if (!mounted) return;
    setState(() {
      _games = games..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _loading = false;
    });
  }

  Future<void> _shareGame(Game game) async {
    final key = GlobalKey();
    final overlayState = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -9999,
        top: -9999,
        child: Material(
          color: Colors.transparent,
          child: RepaintBoundary(
            key: key,
            child: GameShareCard(game: game),
          ),
        ),
      ),
    );
    overlayState.insert(entry);
    await Future.delayed(const Duration(milliseconds: 200));
    await ShareService.shareGameCard(repaintKey: key, game: game);
    entry.remove();
  }

  Future<void> _deleteGame(Game game) async {
    final isSignedIn = AuthService.isSignedIn;
    final colorScheme = Theme.of(context).colorScheme;

    if (!isSignedIn) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error),
          title: Text(Localization.t('past_games.delete_game')),
          content: Text(Localization.t('past_games.delete_game_confirm')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(Localization.t('common.cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.onErrorContainer,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(Localization.t('common.delete')),
            ),
          ],
        ),
      );

      if (confirm == true) {
        await StorageService.deleteGame(game.id);
        _loadGames();
      }
      return;
    }

    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error),
        title: Text(Localization.t('past_games.delete_game')),
        content: Text(Localization.t('past_games.delete_cloud_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(Localization.t('common.cancel')),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(ctx, 'device_only'),
            child: Text(Localization.t('past_games.delete_from_device_only')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.errorContainer,
              foregroundColor: colorScheme.onErrorContainer,
            ),
            onPressed: () => Navigator.pop(ctx, 'everywhere'),
            child: Text(Localization.t('past_games.delete_everywhere')),
          ),
        ],
      ),
    );

    if (choice == 'device_only') {
      await StorageService.deleteGame(game.id);
      _loadGames();
    } else if (choice == 'everywhere') {
      await StorageService.deleteGame(game.id);
      _loadGames();
      if (await CloudService.deleteGame(game.id) || !mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(Localization.t('past_games.delete_cloud_failed')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.medium(
            title: Text(Localization.t('past_games.title')),
          ),
          if (_loading)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(color: colorScheme.primary),
              ),
            )
          else if (_games.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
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
                          Icons.sports_esports_outlined,
                          size: 36,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        Localization.t('past_games.no_games'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              sliver: SliverList.separated(
                itemCount: _games.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) =>
                    _buildGameCard(context, _games[index]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGameCard(BuildContext context, Game game) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final winningTeam = game.leadingTeam;
    final isExpanded = _expandedGameIds.contains(game.id);
    final duration = game.endedAt != null
        ? game.endedAt!.difference(game.createdAt)
        : DateTime.now().difference(game.createdAt);

    final modeBadgeLabel = game.isAmericano
        ? '🃏 AMR'
        : game.isNormalOkey
            ? '🎴 ${Localization.t('game_modes.normal_okey')}'
            : '🀄 101';

    return Card.filled(
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (ctx) => game.isAmericano
                  ? AmericanoGameScreen(game: game)
                  : GameScreen(game: game),
            ),
          ).then((_) => _loadGames());
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Üst satır: Durum / Mod / Tur + Aksiyonlar
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _badge(
                          context,
                          label: game.isFinished
                              ? Localization.t('common.finished')
                              : Localization.t('common.ongoing'),
                          bgColor: game.isFinished
                              ? colorScheme.surfaceContainerHighest
                              : colorScheme.tertiaryContainer,
                          fgColor: game.isFinished
                              ? colorScheme.onSurfaceVariant
                              : colorScheme.onTertiaryContainer,
                        ),
                        _badge(
                          context,
                          label: modeBadgeLabel,
                          bgColor: game.isAmericano
                              ? colorScheme.secondaryContainer
                              : colorScheme.primaryContainer,
                          fgColor: game.isAmericano
                              ? colorScheme.onSecondaryContainer
                              : colorScheme.onPrimaryContainer,
                        ),
                        _badge(
                          context,
                          label: Localization.t(
                            'past_games.round',
                            args: [game.currentRound.toString()],
                          ),
                          bgColor: colorScheme.surfaceContainerHigh,
                          fgColor: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: Localization.t('common.share'),
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.share_rounded,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    onPressed: () => _shareGame(game),
                  ),
                  IconButton(
                    tooltip: Localization.t('past_games.delete_game'),
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: colorScheme.error,
                    ),
                    onPressed: () => _deleteGame(game),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Skor Tablosu
              if (game.isAmericanoSolo)
                _buildSoloScoreboard(context, game)
              else
                _buildTeamScoreboard(context, game, winningTeam),

              const SizedBox(height: 10),

              // Alt satır: Tarih, Süre, Kırılım Toggle
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              color: colorScheme.onSurfaceVariant,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _formatDate(game.createdAt),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.timer_outlined,
                              color: colorScheme.onSurfaceVariant,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _formatDuration(duration),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      setState(() {
                        if (isExpanded) {
                          _expandedGameIds.remove(game.id);
                        } else {
                          _expandedGameIds.add(game.id);
                        }
                      });
                    },
                    icon: Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                    ),
                    label: Text(
                      isExpanded
                          ? Localization.t('past_games.hide_breakdown')
                          : Localization.t('past_games.show_breakdown'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),

              if (isExpanded) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: _buildInlineBreakdown(context, game),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(
    BuildContext context, {
    required String label,
    required Color bgColor,
    required Color fgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fgColor,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
      ),
    );
  }

  Widget _buildTeamScoreboard(
    BuildContext context,
    Game game,
    Team? winningTeam,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final isTeam1Win = winningTeam?.id == game.team1.id;
    final isTeam2Win = winningTeam?.id == game.team2.id;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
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
    final scoreColor = scoreColors.forScore(
      score,
      colorScheme,
      isHigherBetter: isHigherBetter,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: isWinner
            ? colorScheme.secondaryContainer
            : colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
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
                    fontWeight: FontWeight.w700,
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
              color: scoreColor,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSoloScoreboard(BuildContext context, Game game) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final sorted = List<Player>.from(game.allPlayers)
      ..sort((a, b) => a.totalScore.compareTo(b.totalScore));
    final medals = ['🥇', '🥈', '🥉', '4️⃣'];

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: sorted.asMap().entries.map((e) {
          final index = e.key;
          final player = e.value;
          final rank = game.rankOf(player);
          final score = player.totalScore;
          final isFirst = rank == 0;

          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              decoration: BoxDecoration(
                color: isFirst
                    ? colorScheme.secondaryContainer
                    : colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Text(medals[rank], style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(
                    player.name,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isFirst
                          ? colorScheme.onSecondaryContainer
                          : colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$score',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scoreColors.forScore(score, colorScheme),
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInlineBreakdown(BuildContext context, Game game) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Localization.t('stats.detailed_score_breakdown'),
          style: theme.textTheme.labelLarge?.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        ...game.allPlayers.map((player) {
          final breakdown = player.scoreBreakdown;
          final score = player.totalScore;

          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        player.name,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${score > 0 ? "+" : ""}$score',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scoreColors.forScore(
                          score,
                          colorScheme,
                          isHigherBetter: game.isNormalOkey,
                        ),
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
                if (breakdown.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: breakdown.entries.map((e) {
                      final type = e.key;
                      final total = e.value;
                      final count =
                          player.scores.where((s) => s.type == type).length;

                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: scoreColors.containerForScore(
                            total,
                            colorScheme,
                            isHigherBetter: game.isNormalOkey,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${type.emoji} ${type.label}${count > 1 ? " ×$count" : ""}: ${total > 0 ? "+" : ""}$total',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scoreColors.onContainerForScore(
                              total,
                              colorScheme,
                              isHigherBetter: game.isNormalOkey,
                            ),
                            fontWeight: FontWeight.w600,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ] else ...[
                  const SizedBox(height: 2),
                  Text(
                    Localization.t('stats.no_scores'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    if (hours > 0) {
      return Localization.t(
        'past_games.hour_minute',
        args: [hours.toString(), minutes.toString()],
      );
    }
    return Localization.t('past_games.minute', args: [minutes.toString()]);
  }
}
