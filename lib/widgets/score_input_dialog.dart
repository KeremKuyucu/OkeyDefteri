import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/game_models.dart';
import '../screens/tile_scanner_screen.dart';
import '../services/localization_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/text_utils.dart';
import 'beta_badge.dart';

class CalculatorDialog extends StatefulWidget {
  final String title;
  final bool isAmericano;
  final int? cantOpenPoints;

  /// Hesaplayıcı açıldığında hazır gelen taşlar (örn. kamera taramasından)
  final List<int>? initialNumbers;

  const CalculatorDialog({
    super.key,
    required this.title,
    this.isAmericano = false,
    this.cantOpenPoints,
    this.initialNumbers,
  });

  static Future<int?> show(
    BuildContext context, {
    required String title,
    bool isAmericano = false,
    int? cantOpenPoints,
    List<int>? initialNumbers,
  }) {
    return showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => CalculatorDialog(
        title: title,
        isAmericano: isAmericano,
        cantOpenPoints: cantOpenPoints,
        initialNumbers: initialNumbers,
      ),
    );
  }

  @override
  State<CalculatorDialog> createState() => _CalculatorDialogState();
}

class _CalculatorDialogState extends State<CalculatorDialog> {
  late final List<int> _numbers = [...?widget.initialNumbers];

  int get _total => _numbers.fold(0, (sum, n) => sum + n);

  void _triggerSelectionHaptic() {
    if (SettingsService.getVibrationEnabled()) {
      HapticFeedback.selectionClick();
    }
  }

  void _addTile(int value) {
    _triggerSelectionHaptic();
    setState(() {
      _numbers.add(value);
    });
  }

  Future<void> _scanWithCamera() async {
    final tiles = await TileScannerScreen.open(context);
    if (tiles == null || !mounted) return;
    setState(() => _numbers.addAll(tiles));
  }

  void _removeLastNumber() {
    if (_numbers.isNotEmpty) {
      _triggerSelectionHaptic();
      setState(() {
        _numbers.removeLast();
      });
    }
  }

  void _onClear() {
    if (_numbers.isNotEmpty) {
      _triggerSelectionHaptic();
    }
    setState(() {
      _numbers.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.calculate_rounded,
                    color: colorScheme.onPrimaryContainer,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Eklenen taşlar + toplam göstergesi
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Card.filled(
                    color: colorScheme.surfaceContainerHigh,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(minHeight: 54, maxHeight: 108),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: _numbers.isEmpty
                            ? Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  Localization.t('game.calc_empty_hint'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              )
                            : SingleChildScrollView(
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (int i = 0; i < _numbers.length; i++)
                                      InputChip(
                                        label: Text(
                                          '${_numbers[i]}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontFeatures:
                                                AppTheme.tabularFigures,
                                          ),
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        onDeleted: () {
                                          _triggerSelectionHaptic();
                                          setState(
                                              () => _numbers.removeAt(i));
                                        },
                                      ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Σ $_total',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (TileScannerScreen.isSupported) ...[
              FilledButton.tonalIcon(
                onPressed: _scanWithCamera,
                icon: const Icon(Icons.photo_camera_rounded),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(Localization.t('scanner.scan_button'))),
                    const SizedBox(width: 8),
                    const BetaBadge(),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Hızlı bonus / açamadı kısayolları
            if (widget.isAmericano || widget.cantOpenPoints != null) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (widget.isAmericano) ...[
                    ActionChip(
                      avatar: Icon(
                        Icons.style_rounded,
                        size: 16,
                        color: scoreColors.onWarningContainer,
                      ),
                      backgroundColor: scoreColors.warningContainer,
                      label: Text(
                        Localization.t('game.calc_okey_bonus'),
                        style: TextStyle(
                          color: scoreColors.onWarningContainer,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      onPressed: () => _addTile(30),
                    ),
                    ActionChip(
                      avatar: Icon(
                        Icons.auto_awesome_rounded,
                        size: 16,
                        color: scoreColors.onSpecialContainer,
                      ),
                      backgroundColor: scoreColors.specialContainer,
                      label: Text(
                        Localization.t('game.calc_joker_bonus'),
                        style: TextStyle(
                          color: scoreColors.onSpecialContainer,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      onPressed: () => _addTile(50),
                    ),
                  ],
                  if (!widget.isAmericano && widget.cantOpenPoints != null)
                    ActionChip(
                      avatar: Icon(
                        Icons.block_rounded,
                        size: 16,
                        color: colorScheme.onErrorContainer,
                      ),
                      backgroundColor: colorScheme.errorContainer,
                      label: Text(
                        Localization.t(
                          'game.calc_cant_open',
                          args: [widget.cantOpenPoints],
                        ),
                        style: TextStyle(
                          color: colorScheme.onErrorContainer,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      onPressed: () =>
                          Navigator.pop(context, widget.cantOpenPoints),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // 1-13 Tek Dokunuşlu Taş Grid'i
            _buildTileGrid(context),
            const SizedBox(height: 16),

            // Onay butonu
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context, _total),
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: Text(
                  Localization.t('game.calc_confirm', args: [_total]),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTileGrid(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    return Column(
      children: [
        Row(
          children: [
            for (int n = 1; n <= 5; n++) _tileButton(context, n),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (int n = 6; n <= 10; n++) _tileButton(context, n),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (int n = 11; n <= 13; n++) _tileButton(context, n),
            _actionTileButton(
              icon: Icons.backspace_outlined,
              tooltip: Localization.t('common.undo'),
              bgColor: scoreColors.warningContainer,
              fgColor: scoreColors.onWarningContainer,
              onTap: _numbers.isNotEmpty ? _removeLastNumber : null,
            ),
            _actionTileButton(
              icon: Icons.clear_all_rounded,
              tooltip: Localization.t('common.clear'),
              bgColor: colorScheme.errorContainer,
              fgColor: colorScheme.onErrorContainer,
              onTap: _numbers.isNotEmpty ? _onClear : null,
            ),
          ],
        ),
      ],
    );
  }

  Widget _tileButton(BuildContext context, int value) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: FilledButton.tonal(
          onPressed: () => _addTile(value),
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.surfaceContainerHigh,
            foregroundColor: colorScheme.onSurface,
            padding: const EdgeInsets.symmetric(vertical: 14),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            '$value',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionTileButton({
    required IconData icon,
    required String tooltip,
    required Color bgColor,
    required Color fgColor,
    required VoidCallback? onTap,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Tooltip(
          message: tooltip,
          child: FilledButton.tonal(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              backgroundColor: bgColor,
              foregroundColor: fgColor,
              padding: const EdgeInsets.symmetric(vertical: 14),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Icon(icon, size: 22),
          ),
        ),
      ),
    );
  }
}

/// Skor giriş bottom sheet içeriği
class ScoreInputDialog extends StatefulWidget {
  final Player player;
  final int currentRound;
  final List<Player> allPlayers;

  const ScoreInputDialog({
    super.key,
    required this.player,
    required this.currentRound,
    required this.allPlayers,
  });

  static Future<ScoreEntry?> show(
    BuildContext context, {
    required Player player,
    required int currentRound,
    required List<Player> allPlayers,
  }) {
    return showModalBottomSheet<ScoreEntry>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => ScoreInputDialog(
        player: player,
        currentRound: currentRound,
        allPlayers: allPlayers,
      ),
    );
  }

  @override
  State<ScoreInputDialog> createState() => _ScoreInputDialogState();
}

class _ScoreInputDialogState extends State<ScoreInputDialog> {
  final TextEditingController _manualController = TextEditingController();
  late bool _isOkeyFinish;
  late bool _isEldenFinish;
  late bool _isCiftliFinish;

  @override
  void initState() {
    super.initState();
    _isOkeyFinish = widget.allPlayers.any(
      (p) => p.scores.any(
        (s) =>
            s.roundNumber == widget.currentRound &&
            (s.type == ScoreType.okeyAtarakBitti ||
                s.type == ScoreType.okeyAtarakEldenBitti),
      ),
    );
    _isCiftliFinish = widget.allPlayers.any(
      (p) => p.scores.any(
        (s) =>
            s.roundNumber == widget.currentRound &&
            s.type.isFinishType &&
            s.isCiftli,
      ),
    );
    _isEldenFinish = widget.allPlayers.any(
      (p) => p.scores.any(
        (s) =>
            s.roundNumber == widget.currentRound &&
            (s.type == ScoreType.eldenBitti ||
                s.type == ScoreType.okeyAtarakEldenBitti),
      ),
    );
  }

  /// Çiftli gidenin elde kalan taşları ve bitiş ödülü iki katı yazılır;
  /// el sonu penceresi de aynı kuralı uygular.
  bool _isDoubled(ScoreType type) =>
      widget.player.isCiftliGidiyor &&
      (type == ScoreType.eldeKalanTaslar || type.isFinishType);

  void _addScore(
    ScoreType type, {
    int? manualPoints,
    String? causedByPlayerId,
    bool isCauserCiftli = false,
  }) {
    final points = manualPoints ?? type.defaultPoints;
    final isCiftli = _isDoubled(type);
    final isMultiplied =
        !type.isFinishType && type != ScoreType.okeyiniAldilar;
    final finishMultiplier = (_isOkeyFinish ? 2 : 1) *
        (_isEldenFinish ? 2 : 1) *
        (_isCiftliFinish ? 2 : 1);

    final entry = ScoreEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      points: points,
      isCiftli: isCiftli,
      finishMultiplier: isMultiplied ? finishMultiplier : 1,
      isCauserCiftli: isCauserCiftli,
      timestamp: DateTime.now(),
      roundNumber: widget.currentRound,
      causedByPlayerId: causedByPlayerId,
    );
    Navigator.pop(context, entry);
  }

  Future<void> _addScoreWithCausedBy(
    ScoreType type, {
    int? manualPoints,
  }) async {
    if (!type.hasCausedBy) {
      _addScore(type, manualPoints: manualPoints);
      return;
    }

    final opponents = widget.allPlayers
        .where((p) => p.seatIndex % 2 != widget.player.seatIndex % 2)
        .toList();

    final selectedPlayerId = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final colorScheme = theme.colorScheme;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.paddingOf(sheetCtx).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                type.causedByLabel,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              ...opponents.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card.filled(
                    color: colorScheme.surfaceContainerHigh,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: colorScheme.primaryContainer,
                        foregroundColor: colorScheme.onPrimaryContainer,
                        child: Text(
                          initialOf(p.name),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      title: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: type == ScoreType.attigiTasiAldilar &&
                              p.isCiftliGidiyor
                          ? Text(
                              Localization.t('game.double_x2_badge'),
                              style: TextStyle(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : null,
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.pop(sheetCtx, p.id),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.pop(sheetCtx),
                child: Text(Localization.t('common.cancel')),
              ),
            ],
          ),
        );
      },
    );

    if (selectedPlayerId != null && mounted) {
      final causer = widget.allPlayers.firstWhere(
        (p) => p.id == selectedPlayerId,
      );
      final isCauserCiftli =
          type == ScoreType.attigiTasiAldilar && causer.isCiftliGidiyor;
      _addScore(
        type,
        manualPoints: manualPoints,
        causedByPlayerId: selectedPlayerId,
        isCauserCiftli: isCauserCiftli,
      );
    }
  }

  Future<void> _showManualInput(ScoreType type) async {
    if (type == ScoreType.eldeKalanTaslar) {
      final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (sheetCtx) {
          final theme = Theme.of(sheetCtx);
          final colorScheme = theme.colorScheme;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.paddingOf(sheetCtx).bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  Localization.t('game.calc_method_title'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                Card.filled(
                  color: colorScheme.primaryContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: Icon(
                      Icons.calculate_rounded,
                      color: colorScheme.onPrimaryContainer,
                    ),
                    title: Text(
                      Localization.t('game.calc_method_calculator'),
                      style: TextStyle(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      Localization.t('game.calc_method_calculator_desc'),
                      style: TextStyle(
                        color: colorScheme.onPrimaryContainer
                            .withValues(alpha: 0.8),
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: colorScheme.onPrimaryContainer,
                    ),
                    onTap: () => Navigator.pop(sheetCtx, 'calculator'),
                  ),
                ),
                const SizedBox(height: 10),
                Card.filled(
                  color: colorScheme.surfaceContainerHigh,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: Icon(
                      Icons.edit_rounded,
                      color: colorScheme.primary,
                    ),
                    title: Text(
                      Localization.t('game.calc_method_direct'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      Localization.t('game.calc_method_direct_desc'),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.pop(sheetCtx, 'manual'),
                  ),
                ),
                if (TileScannerScreen.isSupported) ...[
                  const SizedBox(height: 10),
                  Card.filled(
                    color: colorScheme.surfaceContainerHigh,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: Icon(
                        Icons.photo_camera_rounded,
                        color: colorScheme.primary,
                      ),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              Localization.t('scanner.scan_button'),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const BetaBadge(),
                        ],
                      ),
                      subtitle: Text(Localization.t('scanner.method_desc')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.pop(sheetCtx, 'camera'),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );

      if (choice == null) return;

      if (choice == 'calculator' || choice == 'camera') {
        if (!mounted) return;
        List<int>? scannedTiles;
        if (choice == 'camera') {
          scannedTiles = await TileScannerScreen.open(context);
          if (scannedTiles == null || !mounted) return;
        }
        final calcResult = await CalculatorDialog.show(
          context,
          title: Localization.t('game.calc_title'),
          initialNumbers: scannedTiles,
        );
        if (calcResult != null && mounted) {
          _addScore(type, manualPoints: calcResult);
        }
      } else {
        if (!mounted) return;
        await _showDirectInput(type);
      }
    } else if (type == ScoreType.attigiTasiAldilar) {
      if (!mounted) return;
      await _showTileTakenInput(type);
    } else {
      if (!mounted) return;
      await _showDirectInput(type);
    }
  }

  Future<void> _showTileTakenInput(ScoreType type) async {
    int? selectedTile;
    final result = await showDialog<int>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final theme = Theme.of(ctx);
          final colorScheme = theme.colorScheme;
          return AlertDialog(
            title: Text(type.label),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  Localization.t('game.select_taken_tile'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(13, (index) {
                    final tile = index + 1;
                    final isSelected = selectedTile == tile;
                    return ChoiceChip(
                      label: Text(
                        '$tile',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      selected: isSelected,
                      onSelected: (_) {
                        setDialogState(() => selectedTile = tile);
                      },
                    );
                  }),
                ),
                if (selectedTile != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      Localization.t(
                        'game.tile_taken_preview',
                        args: ['$selectedTile', '${selectedTile! * 10}'],
                      ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: Text(Localization.t('common.cancel')),
              ),
              FilledButton(
                onPressed: selectedTile == null
                    ? null
                    : () => Navigator.pop(dialogCtx, selectedTile! * 10),
                child: Text(Localization.t('common.save')),
              ),
            ],
          );
        },
      ),
    );

    if (result != null && mounted) {
      await _addScoreWithCausedBy(type, manualPoints: result);
    }
  }

  Future<void> _showDirectInput(ScoreType type) async {
    _manualController.clear();
    final result = await showDialog<int>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(type.label),
        content: TextField(
          controller: _manualController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          autofocus: true,
          style: Theme.of(dialogCtx).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: AppTheme.tabularFigures,
              ),
          decoration: InputDecoration(
            hintText: Localization.t('game.enter_points_hint'),
            suffixText: Localization.t('common.points_unit'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(Localization.t('common.cancel')),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(_manualController.text);
              if (value != null) {
                Navigator.pop(dialogCtx, value);
              }
            },
            child: Text(Localization.t('common.save')),
          ),
        ],
      ),
    );

    if (result != null) {
      if (type.hasCausedBy) {
        _addScoreWithCausedBy(type, manualPoints: result);
      } else {
        _addScore(type, manualPoints: result);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.paddingOf(context).bottom + 24,
          ),
          children: [
            // Oyuncu başlığı
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: colorScheme.primaryContainer,
                  foregroundColor: colorScheme.onPrimaryContainer,
                  child: Text(
                    initialOf(widget.player.name),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.player.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${Localization.t('game.score_label', args: [widget.player.totalScore])} • ${Localization.t('game.round', args: [widget.currentRound])}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Çiftli göstergesi
            if (widget.player.isCiftliGidiyor)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card.filled(
                  color: scoreColors.warningContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.double_arrow_rounded,
                          color: scoreColors.onWarningContainer,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            Localization.t('game.ciftli_banner'),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scoreColors.onWarningContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // BİTİRME bölümü
            _buildSectionHeader(context, Localization.t('game.section_finish')),
            const SizedBox(height: 8),
            _buildScoreTile(
              context,
              ScoreType.normalBitti,
              containerColor: scoreColors.goodContainer,
              onContainerColor: scoreColors.onGoodContainer,
              icon: Icons.emoji_events_rounded,
            ),
            const SizedBox(height: 8),
            _buildScoreTile(
              context,
              ScoreType.eldenBitti,
              containerColor: colorScheme.secondaryContainer,
              onContainerColor: colorScheme.onSecondaryContainer,
              icon: Icons.bolt_rounded,
            ),
            const SizedBox(height: 8),
            _buildScoreTile(
              context,
              ScoreType.okeyAtarakBitti,
              containerColor: scoreColors.specialContainer,
              onContainerColor: scoreColors.onSpecialContainer,
              icon: Icons.style_rounded,
            ),
            const SizedBox(height: 8),
            _buildScoreTile(
              context,
              ScoreType.okeyAtarakEldenBitti,
              containerColor: colorScheme.tertiaryContainer,
              onContainerColor: colorScheme.onTertiaryContainer,
              icon: Icons.auto_awesome_rounded,
            ),
            const SizedBox(height: 18),

            // CEZA bölümü
            _buildSectionHeader(
              context,
              Localization.t('game.section_penalty'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  selected: _isOkeyFinish,
                  label: Text(Localization.t('game.opponent_okey_x2')),
                  selectedColor: scoreColors.warningContainer,
                  checkmarkColor: scoreColors.onWarningContainer,
                  labelStyle: TextStyle(
                    color: _isOkeyFinish
                        ? scoreColors.onWarningContainer
                        : colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (v) => setState(() => _isOkeyFinish = v),
                ),
                FilterChip(
                  selected: _isEldenFinish,
                  label: Text(Localization.t('game.opponent_elden_x2')),
                  selectedColor: colorScheme.secondaryContainer,
                  checkmarkColor: colorScheme.onSecondaryContainer,
                  labelStyle: TextStyle(
                    color: _isEldenFinish
                        ? colorScheme.onSecondaryContainer
                        : colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (v) => setState(() => _isEldenFinish = v),
                ),
                FilterChip(
                  selected: _isCiftliFinish,
                  label: Text(Localization.t('game.opponent_ciftli_x2')),
                  selectedColor: colorScheme.tertiaryContainer,
                  checkmarkColor: colorScheme.onTertiaryContainer,
                  labelStyle: TextStyle(
                    color: _isCiftliFinish
                        ? colorScheme.onTertiaryContainer
                        : colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (v) => setState(() => _isCiftliFinish = v),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildScoreTile(
              context,
              ScoreType.islekAtti,
              containerColor: scoreColors.warningContainer,
              onContainerColor: scoreColors.onWarningContainer,
              icon: Icons.gps_fixed_rounded,
            ),
            const SizedBox(height: 8),
            _buildScoreTile(
              context,
              ScoreType.okeyAtti,
              containerColor: scoreColors.warningContainer,
              onContainerColor: scoreColors.onWarningContainer,
              icon: Icons.style_rounded,
            ),
            const SizedBox(height: 8),
            _buildScoreTile(
              context,
              ScoreType.okeyiniAldilar,
              containerColor: scoreColors.warningContainer,
              onContainerColor: scoreColors.onWarningContainer,
              icon: Icons.swap_horiz_rounded,
            ),
            const SizedBox(height: 8),
            _buildScoreTile(
              context,
              ScoreType.yanlisElActi,
              containerColor: scoreColors.penaltyContainer,
              onContainerColor: scoreColors.onPenaltyContainer,
              icon: Icons.error_outline_rounded,
            ),
            const SizedBox(height: 8),
            _buildScoreTile(
              context,
              ScoreType.acamadi,
              containerColor: scoreColors.penaltyContainer,
              onContainerColor: scoreColors.onPenaltyContainer,
              icon: Icons.block_rounded,
            ),
            const SizedBox(height: 18),

            // MANUEL GİRİŞ bölümü
            _buildSectionHeader(context, Localization.t('game.section_manual')),
            const SizedBox(height: 8),
            _buildScoreTile(
              context,
              ScoreType.attigiTasiAldilar,
              containerColor: colorScheme.surfaceContainerHigh,
              onContainerColor: colorScheme.onSurface,
              icon: Icons.swap_horiz_rounded,
              isManual: true,
            ),
            const SizedBox(height: 8),
            _buildScoreTile(
              context,
              ScoreType.eldeKalanTaslar,
              containerColor: colorScheme.surfaceContainerHigh,
              onContainerColor: colorScheme.onSurface,
              icon: Icons.calculate_outlined,
              isManual: true,
            ),
          ],
        );
      },
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        Expanded(child: Divider(color: colorScheme.outlineVariant)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            title,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
        ),
        Expanded(child: Divider(color: colorScheme.outlineVariant)),
      ],
    );
  }

  Widget _buildScoreTile(
    BuildContext context,
    ScoreType type, {
    required Color containerColor,
    required Color onContainerColor,
    required IconData icon,
    bool isManual = false,
  }) {
    final theme = Theme.of(context);
    final points = type.defaultPoints * (_isDoubled(type) ? 2 : 1);
    final isNegative = points < 0;
    final isFinish = type.isFinishType;
    final unit = Localization.t('common.points_unit');

    return Card.filled(
      color: containerColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          if (isManual) {
            _showManualInput(type);
          } else if (type.hasCausedBy) {
            _addScoreWithCausedBy(type);
          } else {
            _addScore(type);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: onContainerColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: onContainerColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '${type.emoji} ${type.label}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: onContainerColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isFinish) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: onContainerColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '🏆 +1',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: onContainerColor,
                                fontWeight: FontWeight.w800,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isManual
                          ? (type == ScoreType.eldeKalanTaslar
                              ? Localization.t('game.manual_remaining_hint')
                              : Localization.t('game.manual_direct_hint'))
                          : (isFinish
                              ? '${isNegative ? "" : "+"}$points $unit • ${Localization.t('game.points_with_win')}'
                              : '${isNegative ? "" : "+"}$points $unit'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: onContainerColor.withValues(alpha: 0.78),
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isManual ? Icons.edit_rounded : Icons.add_circle_outline_rounded,
                color: onContainerColor.withValues(alpha: 0.8),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _manualController.dispose();
    super.dispose();
  }
}
