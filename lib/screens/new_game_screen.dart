import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../services/career_service.dart';
import '../services/localization_service.dart';
import '../widgets/game_mode_selector.dart';
import '../widgets/quick_player_chips.dart';
import '../widgets/table_preview_widget.dart';
import '../widgets/team_form_card.dart';
import 'americano_game_screen.dart';
import 'game_screen.dart';

class NewGameScreen extends StatefulWidget {
  const NewGameScreen({super.key});

  @override
  State<NewGameScreen> createState() => _NewGameScreenState();
}

class _NewGameScreenState extends State<NewGameScreen> {
  final _team1NameController = TextEditingController(
    text: Localization.t('new_game.team_1'),
  );
  final _team2NameController = TextEditingController(
    text: Localization.t('new_game.team_2'),
  );
  final _player1Controller = TextEditingController();
  final _player2Controller = TextEditingController();
  final _player3Controller = TextEditingController();
  final _player4Controller = TextEditingController();
  GameMode _selectedMode = GameMode.okey101;
  List<String> _knownPlayers = [];

  @override
  void initState() {
    super.initState();
    CareerService.getKnownPlayerNames().then((names) {
      if (mounted) setState(() => _knownPlayers = names);
    });
  }

  @override
  void dispose() {
    _team1NameController.dispose();
    _team2NameController.dispose();
    _player1Controller.dispose();
    _player2Controller.dispose();
    _player3Controller.dispose();
    _player4Controller.dispose();
    super.dispose();
  }

  void _startGame() {
    final p1 = _player1Controller.text.trim();
    final p2 = _player2Controller.text.trim();
    final p3 = _player3Controller.text.trim();
    final p4 = _player4Controller.text.trim();
    final t1 = _team1NameController.text.trim();
    final t2 = _team2NameController.text.trim();

    if (p1.isEmpty || p2.isEmpty || p3.isEmpty || p4.isEmpty) {
      final colorScheme = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            Localization.t('new_game.player_name_required'),
            style: TextStyle(
              color: colorScheme.onErrorContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: colorScheme.errorContainer,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final game = Game(
      id: nowMs.toString(),
      createdAt: DateTime.now(),
      gameMode: _selectedMode,
      team1: Team(
        id: 'team1_$nowMs',
        name: t1.isNotEmpty ? t1 : Localization.t('new_game.team_1'),
        player1: Player(
          id: 'p1_$nowMs',
          name: p1,
          seatIndex: 0,
        ),
        player2: Player(
          id: 'p3_$nowMs',
          name: p3,
          seatIndex: 2,
        ),
      ),
      team2: Team(
        id: 'team2_$nowMs',
        name: t2.isNotEmpty ? t2 : Localization.t('new_game.team_2'),
        player1: Player(
          id: 'p2_$nowMs',
          name: p2,
          seatIndex: 1,
        ),
        player2: Player(
          id: 'p4_$nowMs',
          name: p4,
          seatIndex: 3,
        ),
      ),
    );

    if (_selectedMode == GameMode.americano ||
        _selectedMode == GameMode.americanoSolo) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => AmericanoGameScreen(game: game),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => GameScreen(game: game)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(Localization.t('new_game.title')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Masa düzeni açıklaması
              Card.filled(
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
                          Icon(
                            Icons.info_outline_rounded,
                            color: colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            Localization.t('new_game.table_layout'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        Localization.t('new_game.table_layout_info'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Oyun modu seçimi
              GameModeSelector(
                selectedMode: _selectedMode,
                onModeChanged: (mode) => setState(() => _selectedMode = mode),
              ),
              const SizedBox(height: 20),

              // Kayıtlı oyuncular hızlı seçim
              if (_knownPlayers.isNotEmpty)
                QuickPlayerChips(
                  knownPlayers: _knownPlayers,
                  isPlayerSelected: (name) =>
                      _player1Controller.text == name ||
                      _player2Controller.text == name ||
                      _player3Controller.text == name ||
                      _player4Controller.text == name,
                  onPlayerTapped: _fillNextAvailablePlayer,
                ),

              // Takım 1
              TeamFormCard(
                teamController: _team1NameController,
                player1Label: Localization.t('new_game.player_1_top'),
                player2Label: Localization.t('new_game.player_3_bottom'),
                player1Controller: _player1Controller,
                player2Controller: _player3Controller,
                accentColor: colorScheme.primary,
                accentContainer: colorScheme.primaryContainer,
                onAccentContainer: colorScheme.onPrimaryContainer,
              ),
              const SizedBox(height: 16),

              // Takım 2
              TeamFormCard(
                teamController: _team2NameController,
                player1Label: Localization.t('new_game.player_2_right'),
                player2Label: Localization.t('new_game.player_4_left'),
                player1Controller: _player2Controller,
                player2Controller: _player4Controller,
                accentColor: colorScheme.tertiary,
                accentContainer: colorScheme.tertiaryContainer,
                onAccentContainer: colorScheme.onTertiaryContainer,
              ),
              const SizedBox(height: 20),

              // Mini önizleme
              ListenableBuilder(
                listenable: Listenable.merge([
                  _player1Controller,
                  _player2Controller,
                  _player3Controller,
                  _player4Controller,
                ]),
                builder: (context, _) => TablePreviewWidget(
                  player1Name: _player1Controller.text,
                  player2Name: _player2Controller.text,
                  player3Name: _player3Controller.text,
                  player4Name: _player4Controller.text,
                ),
              ),
              const SizedBox(height: 28),

              // Başla butonu
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  onPressed: _startGame,
                  icon: const Icon(Icons.play_arrow_rounded, size: 26),
                  label: Text(
                    Localization.t('new_game.start_game'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _fillNextAvailablePlayer(String name) {
    if (_player1Controller.text.isEmpty) {
      _player1Controller.text = name;
    } else if (_player2Controller.text.isEmpty &&
        _player1Controller.text != name) {
      _player2Controller.text = name;
    } else if (_player3Controller.text.isEmpty &&
        _player1Controller.text != name &&
        _player2Controller.text != name) {
      _player3Controller.text = name;
    } else if (_player4Controller.text.isEmpty &&
        _player1Controller.text != name &&
        _player2Controller.text != name &&
        _player3Controller.text != name) {
      _player4Controller.text = name;
    } else {
      _player1Controller.text = name;
    }
    setState(() {});
  }
}
