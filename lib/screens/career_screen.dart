import 'package:material_ui/material_ui.dart';

import '../models/player_profile_models.dart';
import '../services/career_service.dart';
import '../services/localization_service.dart';
import '../theme/app_theme.dart';

class CareerScreen extends StatefulWidget {
  const CareerScreen({super.key});

  @override
  State<CareerScreen> createState() => _CareerScreenState();
}

class _CareerScreenState extends State<CareerScreen> {
  bool _isLoading = true;
  List<PlayerProfile> _profiles = [];
  String _searchQuery = '';
  int _selectedFilterIndex = 0; // 0: Galibiyet, 1: Kazanma %, 2: En Az Ceza

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    setState(() => _isLoading = true);
    final profiles = await CareerService.getAllProfiles();
    if (mounted) {
      setState(() {
        _profiles = profiles;
        _isLoading = false;
      });
    }
  }

  List<PlayerProfile> get _filteredProfiles {
    final list = _profiles.where((p) {
      if (_searchQuery.trim().isEmpty) return true;
      return p.name.toLowerCase().contains(_searchQuery.toLowerCase().trim());
    }).toList();

    switch (_selectedFilterIndex) {
      case 0:
        list.sort((a, b) => b.gamesWon.compareTo(a.gamesWon));
      case 1:
        list.sort((a, b) => b.winRate.compareTo(a.winRate));
      case 2:
        list.sort((a, b) => a.averageScore.compareTo(b.averageScore));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadProfiles,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar.medium(
              title: Text(Localization.t('career.title')),
            ),
            if (_isLoading)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: colorScheme.primary),
                ),
              )
            else if (_profiles.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(context),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildSectionTitle(
                      context,
                      Localization.t('career.hall_of_fame'),
                    ),
                    const SizedBox(height: 10),
                    _buildHallOfFame(context),
                    const SizedBox(height: 24),
                    _buildSectionTitle(
                      context,
                      Localization.t('career.best_partners'),
                    ),
                    const SizedBox(height: 10),
                    _buildTopDuos(context),
                    const SizedBox(height: 24),
                    _buildSectionTitle(
                      context,
                      Localization.t('career.player_list'),
                    ),
                    const SizedBox(height: 10),
                    _buildSearchAndFilters(context),
                    const SizedBox(height: 12),
                    ..._filteredProfiles
                        .map((p) => _buildPlayerCard(context, p)),
                  ]),
                ),
              ),
          ],
        ),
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

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.emoji_events_outlined,
                size: 56,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              Localization.t('career.no_data_title'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              Localization.t('career.no_data_desc'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHallOfFame(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    final mvp = List<PlayerProfile>.from(_profiles)
      ..sort((a, b) => b.gamesWon.compareTo(a.gamesWon));
    final topWinner =
        mvp.isNotEmpty && mvp.first.gamesWon > 0 ? mvp.first : null;

    final okeyMasters = List<PlayerProfile>.from(_profiles)
      ..sort((a, b) => b.totalOkeyFinishes.compareTo(a.totalOkeyFinishes));
    final topOkey =
        okeyMasters.isNotEmpty && okeyMasters.first.totalOkeyFinishes > 0
            ? okeyMasters.first
            : null;

    final penaltyKings = List<PlayerProfile>.from(_profiles)
      ..sort((a, b) => b.totalPenalties.compareTo(a.totalPenalties));
    final topPenalty =
        penaltyKings.isNotEmpty && penaltyKings.first.totalPenalties > 0
            ? penaltyKings.first
            : null;

    return Row(
      children: [
        if (topWinner != null)
          Expanded(
            child: _buildFameCard(
              context,
              emoji: '👑',
              badge: Localization.t('career.mvp'),
              name: topWinner.name,
              value: '${topWinner.gamesWon} ${Localization.t('stats.wins')}',
              containerColor: colorScheme.primaryContainer,
              onContainerColor: colorScheme.onPrimaryContainer,
            ),
          ),
        if (topWinner != null && (topOkey != null || topPenalty != null))
          const SizedBox(width: 8),
        if (topOkey != null)
          Expanded(
            child: _buildFameCard(
              context,
              emoji: '🃏',
              badge: Localization.t('career.okey_master'),
              name: topOkey.name,
              value: '${topOkey.totalOkeyFinishes} Okey',
              containerColor: scoreColors.specialContainer,
              onContainerColor: scoreColors.onSpecialContainer,
            ),
          ),
        if (topOkey != null && topPenalty != null) const SizedBox(width: 8),
        if (topPenalty != null)
          Expanded(
            child: _buildFameCard(
              context,
              emoji: '💣',
              badge: Localization.t('career.punished_king'),
              name: topPenalty.name,
              value:
                  '${topPenalty.totalPenalties} ${Localization.t('stats.penalties')}',
              containerColor: colorScheme.errorContainer,
              onContainerColor: colorScheme.onErrorContainer,
            ),
          ),
      ],
    );
  }

  Widget _buildFameCard(
    BuildContext context, {
    required String emoji,
    required String badge,
    required String name,
    required String value,
    required Color containerColor,
    required Color onContainerColor,
  }) {
    final theme = Theme.of(context);
    return Card.filled(
      color: containerColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 4),
            Text(
              badge,
              style: theme.textTheme.labelSmall?.copyWith(
                color: onContainerColor.withValues(alpha: 0.8),
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              name,
              style: theme.textTheme.titleSmall?.copyWith(
                color: onContainerColor,
                fontWeight: FontWeight.w800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              value,
              style: theme.textTheme.labelSmall?.copyWith(
                color: onContainerColor.withValues(alpha: 0.85),
                fontWeight: FontWeight.w600,
                fontFeatures: AppTheme.tabularFigures,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopDuos(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final duos = <String, _DuoRecord>{};

    for (final p in _profiles) {
      for (final partner in p.bestPartners) {
        if (partner.gamesTogether < 1) continue;
        final key = [p.name, partner.partnerName]..sort();
        final duoKey = '${key[0]} & ${key[1]}';

        if (!duos.containsKey(duoKey)) {
          duos[duoKey] = _DuoRecord(
            player1: key[0],
            player2: key[1],
            gamesTogether: partner.gamesTogether,
            winsTogether: partner.winsTogether,
          );
        }
      }
    }

    final duoList = duos.values.toList()
      ..sort((a, b) {
        final rateCmp = b.winRate.compareTo(a.winRate);
        if (rateCmp != 0) return rateCmp;
        return b.gamesTogether.compareTo(a.gamesTogether);
      });

    if (duoList.isEmpty) {
      return Card.filled(
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            Localization.t('career.no_duo_yet'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 98,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: duoList.take(6).length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final duo = duoList[index];
          return SizedBox(
            width: 196,
            child: Card.filled(
              color: colorScheme.secondaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.handshake_rounded,
                          color: colorScheme.onSecondaryContainer,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${duo.player1} & ${duo.player2}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colorScheme.onSecondaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '%${duo.winRate.toStringAsFixed(0)}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colorScheme.onSecondaryContainer,
                            fontWeight: FontWeight.w800,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        Text(
                          '${duo.winsTogether}/${duo.gamesTogether} ${Localization.t('stats.wins')}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSecondaryContainer
                                .withValues(alpha: 0.8),
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchAndFilters(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: Localization.t('career.search_hint'),
            prefixIcon: const Icon(Icons.search_rounded),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          onChanged: (val) => setState(() => _searchQuery = val),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                selected: _selectedFilterIndex == 0,
                label: Text(Localization.t('career.filter_wins')),
                onSelected: (_) => setState(() => _selectedFilterIndex = 0),
              ),
              const SizedBox(width: 8),
              FilterChip(
                selected: _selectedFilterIndex == 1,
                label: Text(Localization.t('career.filter_rate')),
                onSelected: (_) => setState(() => _selectedFilterIndex = 1),
              ),
              const SizedBox(width: 8),
              FilterChip(
                selected: _selectedFilterIndex == 2,
                label: Text(Localization.t('career.filter_least_penalty')),
                onSelected: (_) => setState(() => _selectedFilterIndex = 2),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlayerCard(BuildContext context, PlayerProfile player) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final topPartner = player.topPartner;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card.filled(
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: colorScheme.primaryContainer,
                    foregroundColor: colorScheme.onPrimaryContainer,
                    child: Text(
                      player.name.isNotEmpty
                          ? player.name[0].toUpperCase()
                          : '?',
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
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          Localization.t(
                            'career.matches_summary',
                            args: [
                              player.gamesPlayed,
                              player.gamesWon,
                              player.winRate.toStringAsFixed(0),
                            ],
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: scoreColors.goodContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      Localization.t(
                        'career.avg_score',
                        args: [player.averageScore.toStringAsFixed(0)],
                      ),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scoreColors.onGoodContainer,
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statMiniBadge(
                    context,
                    Localization.t('career.stat_islek'),
                    '${player.totalIslekAtti}',
                    scoreColors.warning,
                  ),
                  _statMiniBadge(
                    context,
                    Localization.t('career.stat_okey'),
                    '${player.totalOkeyFinishes}',
                    scoreColors.special,
                  ),
                  _statMiniBadge(
                    context,
                    '💣 ${Localization.t('stats.penalties')}',
                    '${player.totalPenalties}',
                    scoreColors.penalty,
                  ),
                ],
              ),
              if (topPartner != null && topPartner.gamesTogether > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Text('🤝', style: TextStyle(fontSize: 13)),
                      const SizedBox(width: 6),
                      Text(
                        Localization.t('career.best_partner_prefix'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${topPartner.partnerName} (%${topPartner.winRate.toStringAsFixed(0)})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _statMiniBadge(
    BuildContext context,
    String label,
    String value,
    Color accent,
  ) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: accent,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            fontFeatures: AppTheme.tabularFigures,
          ),
        ),
      ],
    );
  }
}

class _DuoRecord {
  final String player1;
  final String player2;
  final int gamesTogether;
  final int winsTogether;

  _DuoRecord({
    required this.player1,
    required this.player2,
    required this.gamesTogether,
    required this.winsTogether,
  });

  double get winRate =>
      gamesTogether > 0 ? (winsTogether / gamesTogether) * 100 : 0.0;
}
