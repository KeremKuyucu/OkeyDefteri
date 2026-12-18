import 'package:material_ui/material_ui.dart';

import '../services/localization_service.dart';

class QuickPlayerChips extends StatelessWidget {
  final List<String> knownPlayers;
  final bool Function(String) isPlayerSelected;
  final ValueChanged<String> onPlayerTapped;

  const QuickPlayerChips({
    super.key,
    required this.knownPlayers,
    required this.isPlayerSelected,
    required this.onPlayerTapped,
  });

  @override
  Widget build(BuildContext context) {
    if (knownPlayers.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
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
                  Icon(
                    Icons.people_outline_rounded,
                    color: colorScheme.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    Localization.t('new_game.quick_select_players'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: knownPlayers.map((name) {
                  final isUsed = isPlayerSelected(name);
                  return FilterChip(
                    selected: isUsed,
                    label: Text(name),
                    onSelected: (_) => onPlayerTapped(name),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
