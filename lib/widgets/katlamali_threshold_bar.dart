import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../services/localization_service.dart';
import '../theme/app_theme.dart';

/// Katlamalı modda güncel açma barajını gösteren ve yöneten kompakt şerit.
class KatlamaliThresholdBar extends StatelessWidget {
  final int threshold;

  /// Oyun bittiğinde yalnızca son baraj gösterilir, tüm butonlar pasif olur.
  final bool isReadOnly;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onReset;
  final VoidCallback onEnterOpenedHand;

  const KatlamaliThresholdBar({
    super.key,
    required this.threshold,
    this.isReadOnly = false,
    required this.onIncrement,
    required this.onDecrement,
    required this.onReset,
    required this.onEnterOpenedHand,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isRaised = threshold > GameRules.baseKatlamaliThreshold;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Card.filled(
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            children: [
              Icon(
                Icons.trending_up_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  Localization.t('katlamali.threshold_label'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _button(
                icon: Icons.restart_alt_rounded,
                tooltip: Localization.t('katlamali.reset'),
                onPressed: isRaised ? onReset : null,
              ),
              _button(
                icon: Icons.remove_rounded,
                tooltip: Localization.t('katlamali.decrease'),
                onPressed: isRaised ? onDecrement : null,
              ),
              _buildValue(context),
              _button(
                icon: Icons.add_rounded,
                tooltip: Localization.t('katlamali.increase'),
                onPressed: onIncrement,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildValue(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final fgColor = isReadOnly
        ? colorScheme.onSurfaceVariant
        : colorScheme.onPrimaryContainer;

    return Tooltip(
      message: Localization.t('katlamali.enter_opened'),
      child: Material(
        color: isReadOnly
            ? colorScheme.surfaceContainerHighest
            : colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isReadOnly ? null : onEnterOpenedHand,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              '$threshold',
              style: theme.textTheme.titleMedium?.copyWith(
                color: fgColor,
                fontWeight: FontWeight.w800,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _button({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      iconSize: 20,
      icon: Icon(icon),
      onPressed: isReadOnly ? null : onPressed,
    );
  }
}

/// Masada açılan elin puanını soran dialog. Girilen puanı (baraj değil) döndürür.
class KatlamaliOpenedHandDialog extends StatefulWidget {
  final int currentThreshold;

  const KatlamaliOpenedHandDialog({super.key, required this.currentThreshold});

  static Future<int?> show(
    BuildContext context, {
    required int currentThreshold,
  }) {
    return showDialog<int>(
      context: context,
      builder: (_) =>
          KatlamaliOpenedHandDialog(currentThreshold: currentThreshold),
    );
  }

  @override
  State<KatlamaliOpenedHandDialog> createState() =>
      _KatlamaliOpenedHandDialogState();
}

class _KatlamaliOpenedHandDialogState extends State<KatlamaliOpenedHandDialog> {
  final _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final entered = int.tryParse(_controller.text);
    if (entered == null) {
      setState(() => _errorText = Localization.t('katlamali.error_required'));
      return;
    }
    if (entered < widget.currentThreshold) {
      setState(
        () => _errorText = Localization.t(
          'katlamali.error_too_low',
          args: [widget.currentThreshold],
        ),
      );
      return;
    }
    Navigator.pop(context, entered);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(Localization.t('katlamali.dialog_title')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(Localization.t('katlamali.dialog_desc')),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
            decoration: InputDecoration(
              labelText: Localization.t('katlamali.opened_points'),
              hintText: '${widget.currentThreshold}',
              suffixText: Localization.t('common.points_unit'),
              errorText: _errorText,
              errorMaxLines: 2,
            ),
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(Localization.t('common.cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(Localization.t('common.save')),
        ),
      ],
    );
  }
}
