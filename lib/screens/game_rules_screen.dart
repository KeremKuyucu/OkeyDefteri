import 'package:material_ui/material_ui.dart';

import '../models/game_rules_models.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';

class GameRulesScreen extends StatefulWidget {
  final int initialTabIndex;

  const GameRulesScreen({super.key, this.initialTabIndex = 0});

  @override
  State<GameRulesScreen> createState() => _GameRulesScreenState();
}

class _GameRulesScreenState extends State<GameRulesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.homeRules),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: context.l10n.rulesTab101),
            Tab(text: context.l10n.rulesTabAmericano),
            Tab(text: context.l10n.rulesTabClassic),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _build101Rules(context),
          _buildAmericanoRules(context),
          _buildClassicRules(context),
        ],
      ),
    );
  }

  Widget _build101Rules(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _infoCard(
          context,
          title: context.l10n.rulesOkey101ObjectiveTitle,
          icon: Icons.flag_rounded,
          containerColor: colorScheme.primaryContainer,
          onContainerColor: colorScheme.onPrimaryContainer,
          content: context.l10n.rulesOkey101ObjectiveDesc,
        ),
        _sectionHeader(context, context.l10n.rulesSecOpening),
        _ruleTile(
          context,
          title: context.l10n.rulesOkey101SerialTitle,
          badge: context.l10n.rulesOkey101SerialBadge,
          badgeBg: scoreColors.goodContainer,
          badgeFg: scoreColors.onGoodContainer,
          description: context.l10n.rulesOkey101SerialDesc,
        ),
        _ruleTile(
          context,
          title: context.l10n.rulesOkey101PairsTitle,
          badge: context.l10n.rulesOkey101PairsBadge,
          badgeBg: scoreColors.warningContainer,
          badgeFg: scoreColors.onWarningContainer,
          description: context.l10n.rulesOkey101PairsDesc,
        ),
        _ruleTile(
          context,
          title: context.l10n.rulesOkey101FoldTitle,
          badge: context.l10n.rulesOkey101FoldBadge,
          badgeBg: colorScheme.tertiaryContainer,
          badgeFg: colorScheme.onTertiaryContainer,
          description: context.l10n.rulesOkey101FoldDesc,
        ),
        _sectionHeader(context, context.l10n.rulesSecGroundAndMeld),
        _ruleTile(
          context,
          title: context.l10n.rulesOkey101GroundTitle,
          badge: context.l10n.rulesOkey101GroundBadge,
          badgeBg: colorScheme.secondaryContainer,
          badgeFg: colorScheme.onSecondaryContainer,
          description: context.l10n.rulesOkey101GroundDesc,
        ),
        _ruleTile(
          context,
          title: context.l10n.rulesOkey101MeldTitle,
          badge: context.l10n.rulesOkey101MeldBadge,
          badgeBg: scoreColors.goodContainer,
          badgeFg: scoreColors.onGoodContainer,
          description: context.l10n.rulesOkey101MeldDesc,
        ),
        _sectionHeader(context, context.l10n.rulesSecFinishes),
        _scoreRow(
          context,
          context.l10n.rulesScoreNormalFinish,
          context.l10n.rulesPtsMinus101,
          scoreColors.good,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreHandFinish,
          context.l10n.rulesPtsMinus202,
          scoreColors.good,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreOkeyFinish,
          context.l10n.rulesPtsMinus202,
          scoreColors.good,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreOkeyHandFinish,
          context.l10n.rulesPtsMinus404,
          scoreColors.good,
        ),
        _sectionHeader(context, context.l10n.rulesSecPenalties),
        _scoreRow(
          context,
          context.l10n.rulesScoreCantOpen,
          context.l10n.rulesPtsPlus202,
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreIslekPenalty,
          context.l10n.rulesPtsPlus101,
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreOkeyPenalty,
          context.l10n.rulesPtsPlus101,
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreWrongHand,
          context.l10n.rulesPtsPlus101,
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreRemainingTiles,
          context.l10n.rulesPtsRemainingSum,
          scoreColors.penalty,
        ),
      ],
    );
  }

  Widget _buildAmericanoRules(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _infoCard(
          context,
          title: context.l10n.rulesAmericanoAboutTitle,
          icon: Icons.style_rounded,
          containerColor: colorScheme.secondaryContainer,
          onContainerColor: colorScheme.onSecondaryContainer,
          content: context.l10n.rulesAmericanoAboutDesc,
        ),
        _sectionHeader(context, context.l10n.rulesSecScoringRules),
        _ruleTile(
          context,
          title: context.l10n.rulesAmericanoFinishTitle,
          badge: context.l10n.rulesAmericanoFinishBadge,
          badgeBg: scoreColors.goodContainer,
          badgeFg: scoreColors.onGoodContainer,
          description: context.l10n.rulesAmericanoFinishDesc,
        ),
        _ruleTile(
          context,
          title: context.l10n.rulesAmericanoTeamTitle,
          badge: context.l10n.rulesAmericanoTeamBadge,
          badgeBg: colorScheme.primaryContainer,
          badgeFg: colorScheme.onPrimaryContainer,
          description: context.l10n.rulesAmericanoTeamDesc,
        ),
        _ruleTile(
          context,
          title: context.l10n.rulesAmericanoOkeyHandTitle,
          badge: context.l10n.rulesAmericanoOkeyHandBadge,
          badgeBg: scoreColors.penaltyContainer,
          badgeFg: scoreColors.onPenaltyContainer,
          description: context.l10n.rulesAmericanoOkeyHandDesc,
        ),
        _ruleTile(
          context,
          title: context.l10n.rulesAmericanoGroundTitle,
          badge: context.l10n.rulesAmericanoGroundBadge,
          badgeBg: scoreColors.warningContainer,
          badgeFg: scoreColors.onWarningContainer,
          description: context.l10n.rulesAmericanoGroundDesc,
        ),
        _sectionHeader(context, context.l10n.rulesSecPenalties),
        _scoreRow(
          context,
          context.l10n.rulesScoreAmericanoOkeyHand,
          context.l10n.rulesPtsPlus30Hand,
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreAmericanoIslek,
          context.l10n.rulesPtsPlus50,
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreAmericanoCheat,
          context.l10n.rulesPtsPlus50,
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreAmericanoWrongHand,
          context.l10n.rulesPtsPlus50,
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreAmericanoOkeyThrow,
          context.l10n.rulesPtsPlus50,
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreAmericanoIslekFinish,
          context.l10n.rulesPtsPlus100,
          scoreColors.penalty,
        ),
        _sectionHeader(context, context.l10n.rulesSecAmericanoRounds),
        ...AmericanoRound.rounds.map(
          (round) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card.filled(
              color: colorScheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${round.roundNumber}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(round.emoji, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        round.title(context.l10n),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClassicRules(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _infoCard(
          context,
          title: context.l10n.rulesClassicAboutTitle,
          icon: Icons.casino_rounded,
          containerColor: colorScheme.tertiaryContainer,
          onContainerColor: colorScheme.onTertiaryContainer,
          content: context.l10n.rulesClassicAboutDesc,
        ),
        _sectionHeader(context, context.l10n.rulesSecClassicRules),
        _ruleTile(
          context,
          title: context.l10n.rulesClassicDealTitle,
          badge: context.l10n.rulesClassicDealBadge,
          badgeBg: scoreColors.goodContainer,
          badgeFg: scoreColors.onGoodContainer,
          description: context.l10n.rulesClassicDealDesc,
        ),
        _ruleTile(
          context,
          title: context.l10n.rulesClassicPairsTitle,
          badge: context.l10n.rulesClassicPairsBadge,
          badgeBg: scoreColors.warningContainer,
          badgeFg: scoreColors.onWarningContainer,
          description: context.l10n.rulesClassicPairsDesc,
        ),
        _sectionHeader(context, context.l10n.rulesSecClassicScores),
        _scoreRow(
          context,
          context.l10n.rulesScoreClassicNormal,
          context.l10n.rulesPtsMinus1,
          scoreColors.good,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreClassicOkey,
          context.l10n.rulesPtsMinus2,
          scoreColors.good,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreClassicPairs,
          context.l10n.rulesPtsMinus2,
          scoreColors.good,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreClassicBoth,
          context.l10n.rulesPtsMinus4,
          scoreColors.special,
        ),
        _scoreRow(
          context,
          context.l10n.rulesScoreClassicDraw,
          context.l10n.rulesPtsZeroUnchanged,
          colorScheme.onSurfaceVariant,
        ),
      ],
    );
  }

  Widget _infoCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color containerColor,
    required Color onContainerColor,
    required String content,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card.filled(
        color: containerColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: onContainerColor, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: onContainerColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                content,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: onContainerColor.withValues(alpha: 0.88),
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 10, left: 4),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _ruleTile(
    BuildContext context, {
    required String title,
    required String badge,
    required Color badgeBg,
    required Color badgeFg,
    required String description,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badge,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: badgeFg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scoreRow(
    BuildContext context,
    String label,
    String value,
    Color valueColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Card.filled(
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                value,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
