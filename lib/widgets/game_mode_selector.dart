import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../services/localization_service.dart';

class GameModeSelector extends StatelessWidget {
  final GameMode selectedMode;
  final ValueChanged<GameMode> onModeChanged;

  const GameModeSelector({
    super.key,
    required this.selectedMode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isAmericanoSelected = selectedMode == GameMode.americano ||
        selectedMode == GameMode.americanoSolo;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            Localization.t('americano.select_mode'),
            style: theme.textTheme.titleSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _modeCard(context, GameMode.okey101)),
            const SizedBox(width: 10),
            Expanded(child: _modeCard(context, GameMode.normalOkey)),
          ],
        ),
        const SizedBox(height: 10),
        _modeCard(context, GameMode.americano),
        if (isAmericanoSelected) ...[
          const SizedBox(height: 12),
          Card.filled(
            color: colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Localization.t('new_game.americano_mode'),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<GameMode>(
                      segments: [
                        ButtonSegment<GameMode>(
                          value: GameMode.americano,
                          icon: const Icon(Icons.groups_rounded, size: 18),
                          label: Text(Localization.t('new_game.mode_team')),
                        ),
                        ButtonSegment<GameMode>(
                          value: GameMode.americanoSolo,
                          icon: const Icon(Icons.person_rounded, size: 18),
                          label: Text(Localization.t('new_game.mode_solo')),
                        ),
                      ],
                      selected: {selectedMode},
                      onSelectionChanged: (selection) {
                        onModeChanged(selection.first);
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    selectedMode == GameMode.americano
                        ? Localization.t('new_game.mode_team_desc')
                        : Localization.t('new_game.mode_solo_desc'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _modeCard(BuildContext context, GameMode mode) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isAmericano = mode == GameMode.americano;
    final isNormalOkey = mode == GameMode.normalOkey;
    final isSelected = selectedMode == mode ||
        (isAmericano &&
            (selectedMode == GameMode.americano ||
                selectedMode == GameMode.americanoSolo));

    final String label;
    final String emoji;
    final String desc;

    if (isAmericano) {
      label = Localization.t('americano.mode_name');
      emoji = '🃏';
      desc = Localization.t('new_game.desc_americano');
    } else if (isNormalOkey) {
      label = Localization.t('normal_okey.mode_name');
      emoji = '🎴';
      desc = Localization.t('new_game.desc_normal_okey');
    } else {
      label = Localization.t('americano.mode_101');
      emoji = '🀄';
      desc = Localization.t('new_game.desc_101');
    }

    final bgColor = isSelected
        ? colorScheme.primaryContainer
        : colorScheme.surfaceContainerLow;
    final fgColor = isSelected
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurface;
    final subColor = isSelected
        ? colorScheme.onPrimaryContainer.withValues(alpha: 0.78)
        : colorScheme.onSurfaceVariant;

    return Card.filled(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          if (isAmericano) {
            onModeChanged(GameMode.americano);
          } else {
            onModeChanged(mode);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: fgColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: subColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: colorScheme.onPrimaryContainer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
