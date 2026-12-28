import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../l10n/l10n.dart';

class AmericanoPenaltyDialog extends StatefulWidget {
  final Player player;

  const AmericanoPenaltyDialog({
    super.key,
    required this.player,
  });

  static Future<Map<String, bool>?> show(
    BuildContext context, {
    required Player player,
  }) {
    return showModalBottomSheet<Map<String, bool>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => AmericanoPenaltyDialog(player: player),
    );
  }

  @override
  State<AmericanoPenaltyDialog> createState() => _AmericanoPenaltyDialogState();
}

class _AmericanoPenaltyDialogState extends State<AmericanoPenaltyDialog> {
  bool islek = false;
  bool hile = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.onErrorContainer,
                child: const Icon(Icons.warning_amber_rounded, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.player.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      context.l10n.americanoAddPenalty,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilterChip(
                selected: islek,
                selectedColor: colorScheme.errorContainer,
                checkmarkColor: colorScheme.onErrorContainer,
                label: Text(
                  '🎯 ${context.l10n.americanoIslek}',
                  style: TextStyle(
                    color: islek
                        ? colorScheme.onErrorContainer
                        : colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onSelected: (v) => setState(() => islek = v),
              ),
              FilterChip(
                selected: hile,
                selectedColor: colorScheme.errorContainer,
                checkmarkColor: colorScheme.onErrorContainer,
                label: Text(
                  '🚫 ${context.l10n.americanoHile}',
                  style: TextStyle(
                    color: hile
                        ? colorScheme.onErrorContainer
                        : colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onSelected: (v) => setState(() => hile = v),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.l10n.commonCancel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.errorContainer,
                    foregroundColor: colorScheme.onErrorContainer,
                  ),
                  onPressed: (islek || hile)
                      ? () =>
                          Navigator.pop(context, {'islek': islek, 'hile': hile})
                      : null,
                  child: Text(context.l10n.commonSave),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
