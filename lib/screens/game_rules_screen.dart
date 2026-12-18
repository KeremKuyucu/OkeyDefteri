import 'package:material_ui/material_ui.dart';

import '../models/game_rules_models.dart';
import '../services/localization_service.dart';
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
        title: Text(Localization.t('home.rules')),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: Localization.t('rules.tab_101')),
            Tab(text: Localization.t('rules.tab_americano')),
            Tab(text: Localization.t('rules.tab_classic')),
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
          title: Localization.t('rules.okey101_objective_title'),
          icon: Icons.flag_rounded,
          containerColor: colorScheme.primaryContainer,
          onContainerColor: colorScheme.onPrimaryContainer,
          content: Localization.t('rules.okey101_objective_desc'),
        ),
        _sectionHeader(context, Localization.t('rules.sec_opening')),
        _ruleTile(
          context,
          title: Localization.t('rules.okey101_serial_title'),
          badge: Localization.t('rules.okey101_serial_badge'),
          badgeBg: scoreColors.goodContainer,
          badgeFg: scoreColors.onGoodContainer,
          description: Localization.t('rules.okey101_serial_desc'),
        ),
        _ruleTile(
          context,
          title: Localization.t('rules.okey101_pairs_title'),
          badge: Localization.t('rules.okey101_pairs_badge'),
          badgeBg: scoreColors.warningContainer,
          badgeFg: scoreColors.onWarningContainer,
          description: Localization.t('rules.okey101_pairs_desc'),
        ),
        _ruleTile(
          context,
          title: Localization.t('rules.okey101_fold_title'),
          badge: Localization.t('rules.okey101_fold_badge'),
          badgeBg: colorScheme.tertiaryContainer,
          badgeFg: colorScheme.onTertiaryContainer,
          description: Localization.t('rules.okey101_fold_desc'),
        ),
        _sectionHeader(context, Localization.t('rules.sec_ground_and_meld')),
        _ruleTile(
          context,
          title: Localization.t('rules.okey101_ground_title'),
          badge: Localization.t('rules.okey101_ground_badge'),
          badgeBg: colorScheme.secondaryContainer,
          badgeFg: colorScheme.onSecondaryContainer,
          description: Localization.t('rules.okey101_ground_desc'),
        ),
        _ruleTile(
          context,
          title: Localization.t('rules.okey101_meld_title'),
          badge: Localization.t('rules.okey101_meld_badge'),
          badgeBg: scoreColors.goodContainer,
          badgeFg: scoreColors.onGoodContainer,
          description: Localization.t('rules.okey101_meld_desc'),
        ),
        _sectionHeader(context, Localization.t('rules.sec_finishes')),
        _scoreRow(
          context,
          Localization.t('rules.score_normal_finish'),
          Localization.t('rules.pts_minus_101'),
          scoreColors.good,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_hand_finish'),
          Localization.t('rules.pts_minus_202'),
          scoreColors.good,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_okey_finish'),
          Localization.t('rules.pts_minus_202'),
          scoreColors.good,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_okey_hand_finish'),
          Localization.t('rules.pts_minus_404'),
          scoreColors.good,
        ),
        _sectionHeader(context, Localization.t('rules.sec_penalties')),
        _scoreRow(
          context,
          Localization.t('rules.score_cant_open'),
          Localization.t('rules.pts_plus_202'),
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_islek_penalty'),
          Localization.t('rules.pts_plus_101'),
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_okey_penalty'),
          Localization.t('rules.pts_plus_101'),
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_wrong_hand'),
          Localization.t('rules.pts_plus_101'),
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_remaining_tiles'),
          Localization.t('rules.pts_remaining_sum'),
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
          title: Localization.t('rules.americano_about_title'),
          icon: Icons.style_rounded,
          containerColor: colorScheme.secondaryContainer,
          onContainerColor: colorScheme.onSecondaryContainer,
          content: Localization.t('rules.americano_about_desc'),
        ),
        _sectionHeader(context, Localization.t('rules.sec_scoring_rules')),
        _ruleTile(
          context,
          title: Localization.t('rules.americano_finish_title'),
          badge: Localization.t('rules.americano_finish_badge'),
          badgeBg: scoreColors.goodContainer,
          badgeFg: scoreColors.onGoodContainer,
          description: Localization.t('rules.americano_finish_desc'),
        ),
        _ruleTile(
          context,
          title: Localization.t('rules.americano_team_title'),
          badge: Localization.t('rules.americano_team_badge'),
          badgeBg: colorScheme.primaryContainer,
          badgeFg: colorScheme.onPrimaryContainer,
          description: Localization.t('rules.americano_team_desc'),
        ),
        _ruleTile(
          context,
          title: Localization.t('rules.americano_okey_hand_title'),
          badge: Localization.t('rules.americano_okey_hand_badge'),
          badgeBg: scoreColors.penaltyContainer,
          badgeFg: scoreColors.onPenaltyContainer,
          description: Localization.t('rules.americano_okey_hand_desc'),
        ),
        _ruleTile(
          context,
          title: Localization.t('rules.americano_ground_title'),
          badge: Localization.t('rules.americano_ground_badge'),
          badgeBg: scoreColors.warningContainer,
          badgeFg: scoreColors.onWarningContainer,
          description: Localization.t('rules.americano_ground_desc'),
        ),
        _sectionHeader(context, Localization.t('rules.sec_penalties')),
        _scoreRow(
          context,
          Localization.t('rules.score_americano_okey_hand'),
          Localization.t('rules.pts_plus_30_hand'),
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_americano_islek'),
          Localization.t('rules.pts_plus_50'),
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_americano_cheat'),
          Localization.t('rules.pts_plus_50'),
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_americano_wrong_hand'),
          Localization.t('rules.pts_plus_50'),
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_americano_okey_throw'),
          Localization.t('rules.pts_plus_50'),
          scoreColors.penalty,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_americano_islek_finish'),
          Localization.t('rules.pts_plus_100'),
          scoreColors.penalty,
        ),
        _sectionHeader(context, Localization.t('rules.sec_americano_rounds')),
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
                        round.title,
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
          title: Localization.t('rules.classic_about_title'),
          icon: Icons.casino_rounded,
          containerColor: colorScheme.tertiaryContainer,
          onContainerColor: colorScheme.onTertiaryContainer,
          content: Localization.t('rules.classic_about_desc'),
        ),
        _sectionHeader(context, Localization.t('rules.sec_classic_rules')),
        _ruleTile(
          context,
          title: Localization.t('rules.classic_deal_title'),
          badge: Localization.t('rules.classic_deal_badge'),
          badgeBg: scoreColors.goodContainer,
          badgeFg: scoreColors.onGoodContainer,
          description: Localization.t('rules.classic_deal_desc'),
        ),
        _ruleTile(
          context,
          title: Localization.t('rules.classic_pairs_title'),
          badge: Localization.t('rules.classic_pairs_badge'),
          badgeBg: scoreColors.warningContainer,
          badgeFg: scoreColors.onWarningContainer,
          description: Localization.t('rules.classic_pairs_desc'),
        ),
        _sectionHeader(context, Localization.t('rules.sec_classic_scores')),
        _scoreRow(
          context,
          Localization.t('rules.score_classic_normal'),
          Localization.t('rules.pts_minus_1'),
          scoreColors.good,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_classic_okey'),
          Localization.t('rules.pts_minus_2'),
          scoreColors.good,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_classic_pairs'),
          Localization.t('rules.pts_minus_2'),
          scoreColors.good,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_classic_both'),
          Localization.t('rules.pts_minus_4'),
          scoreColors.special,
        ),
        _scoreRow(
          context,
          Localization.t('rules.score_classic_draw'),
          Localization.t('rules.pts_zero_unchanged'),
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
