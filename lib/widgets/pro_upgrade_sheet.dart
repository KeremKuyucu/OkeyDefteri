import 'package:material_ui/material_ui.dart';

import '../services/ad_service.dart';
import '../services/localization_service.dart';
import '../services/purchase_service.dart';
import '../theme/app_theme.dart';

enum _ProAction { buy, restore, rewardedAd }

/// Tek seferlik Pro paketini tanıtan ve satın alma akışını yürüten bottom sheet.
class ProUpgradeSheet extends StatefulWidget {
  /// Kamera kapısından açıldığında "reklam izle, hak kazan" seçeneğini gösterir
  /// ve erişim kazanıldığında sheet'i kapatıp akışı sürdürür.
  final bool showRewardedOption;

  const ProUpgradeSheet({super.key, this.showRewardedOption = false});

  /// Kullanıcı Pro alarak veya reklam izleyerek erişim kazandıysa true döner.
  static Future<bool> show(
    BuildContext context, {
    bool showRewardedOption = false,
  }) async {
    final gainedAccess = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ProUpgradeSheet(showRewardedOption: showRewardedOption),
    );
    return gainedAccess ?? false;
  }

  @override
  State<ProUpgradeSheet> createState() => _ProUpgradeSheetState();
}

class _ProUpgradeSheetState extends State<ProUpgradeSheet> {
  _ProAction? _activeAction;
  String? _message;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    if (widget.showRewardedOption) AdService.loadRewardedAd();
  }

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

  /// Kamera kapısından gelindiyse kullanıcıyı bekletmeden taramaya geçirir.
  void _finishWithAccess(String messageKey) {
    if (!mounted) return;
    if (widget.showRewardedOption) {
      Navigator.pop(context, true);
    } else {
      _finish(messageKey);
    }
  }

  Future<void> _buy() async {
    _start(_ProAction.buy);
    switch (await PurchaseService.buyPro()) {
      case ProPurchaseResult.purchased:
        _finishWithAccess('pro.purchase_success');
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
        _finishWithAccess('pro.restore_found');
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

  Future<void> _watchAd() async {
    _start(_ProAction.rewardedAd);
    var isEarned = false;
    await AdService.showRewardedAd(
      isStillWanted: () => mounted,
      onRewardEarned: () {
        isEarned = true;
        PurchaseService.grantRewardedScanCredits();
      },
      onDismissed: () {
        if (isEarned) {
          _finishWithAccess('pro.reward_earned');
        } else {
          _finish('pro.reward_closed_early', isError: true);
        }
      },
      onFailed: (_) => _finish('pro.reward_unavailable', isError: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        PurchaseService.isProNotifier,
        PurchaseService.scanCreditsNotifier,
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
            const SizedBox(height: 10),
            _benefitCard(
              context,
              icon: Icons.photo_camera_rounded,
              title: Localization.t('pro.benefit_scan'),
              description: Localization.t('pro.benefit_scan_desc'),
            ),
            if (_message != null) ...[
              const SizedBox(height: 14),
              _messageCard(context, _message!),
            ],
            const SizedBox(height: 18),
            if (isPro) ...[
              if (widget.showRewardedOption)
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(Localization.t('pro.continue_to_scan')),
                ),
            ] else
              ..._buildActions(context),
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
      if (widget.showRewardedOption) ...[
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          onPressed: isIdle ? _watchAd : null,
          icon: _actionIcon(
            _ProAction.rewardedAd,
            Icons.play_circle_outline_rounded,
          ),
          label: Text(
            Localization.t(
              'pro.watch_ad',
              args: [PurchaseService.creditsPerRewardedAd],
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          Localization.t(
            'pro.credits_left',
            args: [PurchaseService.scanCreditsNotifier.value],
          ),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontFeatures: AppTheme.tabularFigures,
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
