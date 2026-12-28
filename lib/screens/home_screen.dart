import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/game_models.dart';
import '../services/auth_service.dart';
import '../services/cloud_service.dart';
import '../services/localization_service.dart';
import '../services/settings_service.dart';
import '../services/storage_service.dart';
import '../widgets/active_game_card.dart';
import '../widgets/cloud_backup_sheet.dart';
import '../widgets/home_quick_tips_widget.dart';
import '../widgets/settings_sheet.dart';
import 'americano_game_screen.dart';
import 'career_screen.dart';
import 'game_rules_screen.dart';
import 'game_screen.dart';
import 'new_game_screen.dart';
import 'past_games_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Game? _activeGame;
  int _totalGames = 0;
  bool _isSyncing = false;
  late bool _quickTipsDismissed;
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _quickTipsDismissed = SettingsService.getQuickTipsDismissed();
    _loadData();
    _authSub = AuthService.authStateChanges.listen((data) {
      if (data.event == AuthChangeEvent.signedIn) {
        _autoSyncOnSignIn();
      } else if (data.event == AuthChangeEvent.signedOut) {
        if (mounted) {
          _loadData();
          setState(() {});
        }
      }
    });
  }

  Future<void> _loadData() async {
    final activeGame = await StorageService.getActiveGame();
    final games = await StorageService.getSavedGames();
    if (mounted) {
      if (activeGame != null && activeGame.isFinished) {
        await StorageService.clearActiveGame();
        setState(() {
          _activeGame = null;
          _totalGames = games.length;
        });
      } else {
        setState(() {
          _activeGame = activeGame;
          _totalGames = games.length;
        });
      }
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: isError
              ? TextStyle(
                  color: colorScheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                )
              : null,
        ),
        backgroundColor: isError ? colorScheme.errorContainer : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ──────────────────────────────────────────────
  // Cloud / Auth Metodları
  // ──────────────────────────────────────────────

  Future<void> _signInWithGoogle() async {
    try {
      final error = await AuthService.signInWithGoogle();
      if (error != null && mounted) {
        _showSnackBar(error, isError: true);
      }
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        _showSnackBar(
          Localization.t('cloud.sign_in_error', args: [e.toString()]),
          isError: true,
        );
      }
    }
  }

  Future<void> _signOut() async {
    setState(() => _isSyncing = true);
    try {
      await AuthService.signOut();
      if (mounted) {
        _showSnackBar(Localization.t('cloud.signed_out'));
        await _loadData();
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _autoSyncOnSignIn() async {
    if (!AuthService.isSignedIn) return;
    if (mounted) setState(() => _isSyncing = true);
    try {
      final localGames = await StorageService.getSavedGames();
      final newGames = await CloudService.fetchAndMerge(localGames);
      for (final game in newGames) {
        await StorageService.saveGame(game);
      }
      if (!mounted) return;
      await _loadData();
      if (!mounted) return;
      if (newGames.isNotEmpty) {
        _showSnackBar(
          Localization.t(
            'cloud.auto_sync_success',
            args: [newGames.length.toString()],
          ),
        );
      }
    } catch (e) {
      debugPrint('Auto-sync on sign-in error: $e');
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _restoreFromCloud() async {
    if (!AuthService.isSignedIn) return;
    setState(() => _isSyncing = true);
    try {
      final localGames = await StorageService.getSavedGames();
      final newGames = await CloudService.fetchAndMerge(localGames);
      for (final game in newGames) {
        await StorageService.saveGame(game);
      }
      if (mounted) {
        _showSnackBar(
          newGames.isEmpty
              ? Localization.t('cloud.up_to_date')
              : Localization.t(
                  'cloud.restore_success',
                  args: [newGames.length.toString()],
                ),
        );
        await _loadData();
      }
    } catch (e) {
      debugPrint('Restore from cloud error: $e');
      _showSnackBar(Localization.t('cloud.restore_failed'), isError: true);
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _syncAllToCloud() async {
    if (!AuthService.isSignedIn) return;
    setState(() => _isSyncing = true);
    try {
      final games = await StorageService.getSavedGames();
      final count = await CloudService.pushLocalGames(games);
      final failed = games.length - count;
      if (failed == 0) {
        _showSnackBar(
          Localization.t('cloud.push_success', args: [count.toString()]),
        );
      } else {
        _showSnackBar(
          count == 0
              ? Localization.t('cloud.push_failed')
              : Localization.t(
                  'cloud.push_partial',
                  args: [count.toString(), failed.toString()],
                ),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  void _showCloudMenu(BuildContext context) {
    CloudBackupSheet.show(
      context,
      onRestore: _restoreFromCloud,
      onSyncAll: _syncAllToCloud,
      onSignOut: _signOut,
      onSignInWithGoogle: _signInWithGoogle,
    );
  }

  void _showSettings() {
    SettingsSheet.show(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 64,
        leading: Center(
          child: StreamBuilder<AuthState>(
            stream: AuthService.authStateChanges,
            builder: (context, _) {
              final isSignedIn = AuthService.isSignedIn;
              final avatarUrl = AuthService.avatarUrl;
              return IconButton(
                tooltip: Localization.t('cloud.title'),
                onPressed: () => _showCloudMenu(context),
                icon: _isSyncing
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: colorScheme.primary,
                        ),
                      )
                    : isSignedIn && avatarUrl != null
                        ? CircleAvatar(
                            radius: 16,
                            backgroundColor: colorScheme.primaryContainer,
                            backgroundImage: NetworkImage(avatarUrl),
                          )
                        : Icon(
                            isSignedIn
                                ? Icons.cloud_done_rounded
                                : Icons.cloud_outlined,
                            color: isSignedIn
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
              );
            },
          ),
        ),
        actions: [
          IconButton(
            tooltip: Localization.t('settings.title'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: _showSettings,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context),
              const SizedBox(height: 28),

              // Aktif oyun kartı
              if (_activeGame != null && !_activeGame!.isFinished)
                ActiveGameCard(
                  game: _activeGame!,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => _activeGame!.isAmericano
                            ? AmericanoGameScreen(game: _activeGame!)
                            : GameScreen(game: _activeGame!),
                      ),
                    ).then((_) => _loadData());
                  },
                ),

              // Ana birincil aksiyon: Yeni Oyun
              _HomeActionCard(
                icon: Icons.add_circle_rounded,
                label: Localization.t('home.new_game'),
                subtitle: Localization.t('home.new_game_subtitle'),
                containerColor: colorScheme.primaryContainer,
                contentColor: colorScheme.onPrimaryContainer,
                iconContainerColor: colorScheme.primary,
                iconColor: colorScheme.onPrimary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          NewGameScreen(onGameClosed: _loadData),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              // İkincil navigasyon bento satırı (Geçmiş Oyunlar + Oyuncu Karneleri)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _HomeCompactCard(
                        icon: Icons.history_rounded,
                        label: Localization.t('home.past_games'),
                        subtitle: Localization.t(
                          'home.past_games_info',
                          args: [_totalGames],
                        ),
                        iconContainerColor: colorScheme.secondaryContainer,
                        iconColor: colorScheme.onSecondaryContainer,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const PastGamesScreen(),
                            ),
                          ).then((_) => _loadData());
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _HomeCompactCard(
                        icon: Icons.emoji_events_rounded,
                        label: Localization.t('home.career'),
                        subtitle: Localization.t('home.career_subtitle'),
                        iconContainerColor: colorScheme.tertiaryContainer,
                        iconColor: colorScheme.onTertiaryContainer,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const CareerScreen(),
                            ),
                          ).then((_) => _loadData());
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              _HomeActionCard(
                icon: Icons.auto_stories_rounded,
                label: Localization.t('home.rules'),
                subtitle: Localization.t('home.rules_subtitle'),
                containerColor: colorScheme.surfaceContainerLow,
                contentColor: colorScheme.onSurface,
                iconContainerColor: colorScheme.surfaceContainerHighest,
                iconColor: colorScheme.primary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const GameRulesScreen(),
                    ),
                  );
                },
              ),
              if (!_quickTipsDismissed) ...[
                const SizedBox(height: 20),
                HomeQuickTipsWidget(
                  onDismiss: () async {
                    await SettingsService.setQuickTipsDismissed(true);
                    if (mounted) {
                      setState(() => _quickTipsDismissed = true);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      children: [
        Image.asset(
          'assets/images/logo_foreground.webp',
          width: 108,
          height: 108,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: 14),
        Text(
          Localization.t('home.okey_defteri'),
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }
}

class _HomeActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color containerColor;
  final Color contentColor;
  final Color iconContainerColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _HomeActionCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.containerColor,
    required this.contentColor,
    required this.iconContainerColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card.filled(
      color: containerColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: iconContainerColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: iconColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: contentColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: contentColor.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: contentColor.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeCompactCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color iconContainerColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _HomeCompactCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.iconContainerColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card.filled(
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconContainerColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
