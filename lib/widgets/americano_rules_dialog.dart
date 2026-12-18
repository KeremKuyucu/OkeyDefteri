import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../services/localization_service.dart';
import '../theme/app_theme.dart';

class AmericanoRulesDialog extends StatelessWidget {
  final int? currentRound;

  const AmericanoRulesDialog({
    super.key,
    this.currentRound,
  });

  static void show(BuildContext context, {int? currentRound}) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AmericanoRulesDialog(currentRound: currentRound),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AlertDialog(
      icon: Icon(Icons.menu_book_rounded, color: colorScheme.primary),
      title: Text(Localization.t('americano.game_rules')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Localization.t('americano.rules_text'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 10),
            ...AmericanoRound.rounds.map((r) {
              final isCurrent = currentRound == r.roundNumber;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? colorScheme.primaryContainer
                            : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${r.roundNumber}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: isCurrent
                              ? colorScheme.onPrimaryContainer
                              : colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        r.title,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isCurrent
                              ? colorScheme.onSurface
                              : colorScheme.onSurfaceVariant,
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
      actions: [
        FilledButton.tonal(
          onPressed: () => Navigator.pop(context),
          child: Text(Localization.t('common.close')),
        ),
      ],
    );
  }
}
