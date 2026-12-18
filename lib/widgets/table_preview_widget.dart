import 'package:material_ui/material_ui.dart';

import '../services/localization_service.dart';

class TablePreviewWidget extends StatelessWidget {
  final String player1Name;
  final String player2Name;
  final String player3Name;
  final String player4Name;

  const TablePreviewWidget({
    super.key,
    required this.player1Name,
    required this.player2Name,
    required this.player3Name,
    required this.player4Name,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final p1 = player1Name.isEmpty
        ? Localization.t('new_game.player_1')
        : player1Name;
    final p2 = player2Name.isEmpty
        ? Localization.t('new_game.player_2')
        : player2Name;
    final p3 = player3Name.isEmpty
        ? Localization.t('new_game.player_3')
        : player3Name;
    final p4 = player4Name.isEmpty
        ? Localization.t('new_game.player_4')
        : player4Name;

    return Card.filled(
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: SizedBox(
        height: 232,
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Ortadaki masa karesi
              Container(
                width: 116,
                height: 116,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(
                  Icons.style_rounded,
                  size: 36,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              Positioned(
                top: 0,
                child: _miniPlayer(
                  context,
                  p1,
                  colorScheme.primaryContainer,
                  colorScheme.onPrimaryContainer,
                ),
              ),
              Positioned(
                right: 0,
                child: _miniPlayer(
                  context,
                  p2,
                  colorScheme.tertiaryContainer,
                  colorScheme.onTertiaryContainer,
                ),
              ),
              Positioned(
                bottom: 0,
                child: _miniPlayer(
                  context,
                  p3,
                  colorScheme.primaryContainer,
                  colorScheme.onPrimaryContainer,
                ),
              ),
              Positioned(
                left: 0,
                child: _miniPlayer(
                  context,
                  p4,
                  colorScheme.tertiaryContainer,
                  colorScheme.onTertiaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniPlayer(
    BuildContext context,
    String name,
    Color bgColor,
    Color fgColor,
  ) {
    final label = name.length > 10 ? '${name.substring(0, 10)}…' : name;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: fgColor,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
