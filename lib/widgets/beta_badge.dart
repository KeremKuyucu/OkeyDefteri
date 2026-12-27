import 'package:material_ui/material_ui.dart';

import '../services/localization_service.dart';

/// Henüz deneme aşamasındaki özelliklerin yanında duran küçük etiket.
class BetaBadge extends StatelessWidget {
  const BetaBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.tertiary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        Localization.t('scanner.beta'),
        style: theme.textTheme.labelSmall?.copyWith(
          color: colorScheme.onTertiary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
