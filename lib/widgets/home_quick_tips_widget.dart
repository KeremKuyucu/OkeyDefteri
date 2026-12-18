import 'package:material_ui/material_ui.dart';

import '../services/localization_service.dart';

class HomeQuickTipsWidget extends StatelessWidget {
  final VoidCallback? onDismiss;

  const HomeQuickTipsWidget({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card.filled(
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 14, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  color: colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    Localization.t('home.quick_tips'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (onDismiss != null)
                  IconButton(
                    tooltip: Localization.t('common.dismiss'),
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onPressed: onDismiss,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _TipRow(
              icon: Icons.touch_app_rounded,
              text: Localization.t('home.quick_tips_1'),
            ),
            const SizedBox(height: 10),
            _TipRow(
              icon: Icons.undo_rounded,
              text: Localization.t('home.quick_tips_2'),
            ),
            const SizedBox(height: 10),
            _TipRow(
              icon: Icons.calculate_rounded,
              text: Localization.t('home.quick_tips_3'),
            ),
            const SizedBox(height: 10),
            _TipRow(
              icon: Icons.groups_rounded,
              text: Localization.t('home.quick_tips_4'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TipRow({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: colorScheme.onSurfaceVariant,
            size: 18,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
