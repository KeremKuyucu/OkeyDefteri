import 'package:material_ui/material_ui.dart';

import '../services/localization_service.dart';
import '../services/purchase_service.dart';
import '../theme/app_theme.dart';

enum _ProAction { buy, restore }

/// Tek seferlik Pro paketini tanıtan ve satın alma akışını yürüten bottom sheet.
class ProUpgradeSheet extends StatefulWidget {
  const ProUpgradeSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const ProUpgradeSheet(),
  );

  @override
  State<ProUpgradeSheet> createState() => _ProUpgradeSheetState();
}

class _ProUpgradeSheetState extends State<ProUpgradeSheet> {
  _ProAction? _activeAction;
  String? _message;
  bool _isError = false;

  void _start(_ProAction action) {
    setState(() {
      _activeAction = action;
      _message = null;
    });
  }

  void _finish(String messageKey, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _activeAction = null;
      _message = Localization.t(messageKey);
      _isError = isError;
    });
  }

  Future<void> _buy() async {
    _start(_ProAction.buy);
    switch (await PurchaseService.buyPro()) {
      case ProPurchaseResult.purchased:
        _finish('pro.purchase_success');
      case ProPurchaseResult.pending:
        _finish('pro.purchase_pending');
      case ProPurchaseResult.canceled:
        _finish('pro.purchase_canceled');
      case ProPurchaseResult.unavailable:
        _finish('pro.store_unavailable', isError: true);
      case ProPurchaseResult.productNotFound:
        _finish('pro.product_unavailable', isError: true);
      case ProPurchaseResult.error:
        _finish('pro.purchase_error', isError: true);
    }
  }

  Future<void> _restore() async {
    _start(_ProAction.restore);
    switch (await PurchaseService.restorePurchases()) {
      case ProRestoreResult.restored:
        _finish('pro.restore_found');
      case ProRestoreResult.pending:
        _finish('pro.purchase_pending');
      case ProRestoreResult.notFound:
        _finish('pro.restore_not_found');
      case ProRestoreResult.unavailable:
        _finish('pro.store_unavailable', isError: true);
      case ProRestoreResult.error:
        _finish('pro.restore_error', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        PurchaseService.isProNotifier,
        PurchaseService.productNotifier,
      ]),
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isPro = PurchaseService.isProNotifier.value;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.workspace_premium_rounded,
                  color: colorScheme.primary,
                  size: 30,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    Localization.t('pro.title'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                if (isPro) const ProActiveBadge(),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              Localization.t(isPro ? 'pro.active_desc' : 'pro.one_time_note'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            _benefitCard(
              context,
              icon: Icons.block_rounded,
              title: Localization.t('pro.benefit_no_ads'),
              description: Localization.t('pro.benefit_no_ads_desc'),
            ),
            if (_message != null) ...[
              const SizedBox(height: 14),
              _messageCard(context, _message!),
            ],
            if (!isPro) ...[
              const SizedBox(height: 18),
              ..._buildActions(context),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildActions(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasPrice = PurchaseService.productNotifier.value != null;
    final isIdle = _activeAction == null;

    return [
      FilledButton.icon(
        onPressed: isIdle ? _buy : null,
        icon: _actionIcon(_ProAction.buy, Icons.workspace_premium_rounded),
        label: Text(
          hasPrice
              ? Localization.t(
                  'pro.buy_with_price',
                  args: [PurchaseService.proPriceLabel],
                )
              : Localization.t('pro.buy'),
          style: const TextStyle(fontFeatures: AppTheme.tabularFigures),
        ),
      ),
      if (!hasPrice) ...[
        const SizedBox(height: 6),
        Text(
          PurchaseService.proPriceLabel,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
      const SizedBox(height: 4),
      TextButton.icon(
        onPressed: isIdle ? _restore : null,
        icon: _actionIcon(_ProAction.restore, Icons.restore_rounded),
        label: Text(Localization.t('pro.restore')),
      ),
    ];
  }

  Widget _actionIcon(_ProAction action, IconData icon) {
    if (_activeAction != action) return Icon(icon);
    return const SizedBox.square(
      dimension: 18,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }

  Widget _benefitCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card.filled(
      color: colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ListTile(
        leading: Icon(icon, color: colorScheme.primary),
        title: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          description,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _messageCard(BuildContext context, String message) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card.filled(
      color: _isError
          ? colorScheme.errorContainer
          : colorScheme.secondaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(
          message,
          style: TextStyle(
            color: _isError
                ? colorScheme.onErrorContainer
                : colorScheme.onSecondaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Pro paketin etkin olduğunu belirten rozet.
class ProActiveBadge extends StatelessWidget {
  const ProActiveBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final scoreColors = OkeyScoreColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scoreColors.goodContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        Localization.t('pro.active'),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: scoreColors.onGoodContainer,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
