import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/game_models.dart';
import '../services/localization_service.dart';
import '../theme/app_theme.dart';

class CalculatorDialog extends StatefulWidget {
  final String title;

  const CalculatorDialog({super.key, required this.title});

  static Future<int?> show(BuildContext context, {required String title}) {
    return showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => CalculatorDialog(title: title),
    );
  }

  @override
  State<CalculatorDialog> createState() => _CalculatorDialogState();
}

class _CalculatorDialogState extends State<CalculatorDialog> {
  final List<int> _numbers = [];
  String _currentInput = '';

  int get _total => _numbers.fold(0, (sum, n) => sum + n);

  void _addNumber() {
    if (_currentInput.isNotEmpty) {
      setState(() {
        _numbers.add(int.parse(_currentInput));
        _currentInput = '';
      });
    }
  }

  void _removeLastNumber() {
    if (_numbers.isNotEmpty) {
      setState(() {
        _numbers.removeLast();
      });
    }
  }

  void _onDigit(String digit) {
    setState(() {
      _currentInput += digit;
    });
  }

  void _onBackspace() {
    if (_currentInput.isNotEmpty) {
      setState(() {
        _currentInput = _currentInput.substring(0, _currentInput.length - 1);
      });
    }
  }

  void _onClear() {
    setState(() {
      _currentInput = '';
      _numbers.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final previewTotal =
        _total + (_currentInput.isNotEmpty ? int.tryParse(_currentInput) ?? 0 : 0);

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

            // Girilen taşlar
            Card.filled(
              color: colorScheme.surfaceContainerHigh,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52, maxHeight: 112),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: _numbers.isEmpty
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '0',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontFeatures: AppTheme.tabularFigures,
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
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                                  ),
                                  onDeleted: () {
                                    setState(() => _numbers.removeAt(i));
                                  },
                                ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Mevcut giriş ve toplam
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      _currentInput.isEmpty ? '0' : _currentInput,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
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
            const SizedBox(height: 16),

            // Numpad
            _buildNumpad(context),
            const SizedBox(height: 16),

            // Onay butonu
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context, previewTotal),
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: Text(
                  'Onayla ($previewTotal puan)',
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

  Widget _buildNumpad(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    return Column(
      children: [
        Row(
          children: [
            _numButton(context, '1'),
            _numButton(context, '2'),
            _numButton(context, '3'),
            _actionButton(
              Icons.backspace_outlined,
              _onBackspace,
              scoreColors.warningContainer,
              scoreColors.onWarningContainer,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            _numButton(context, '4'),
            _numButton(context, '5'),
            _numButton(context, '6'),
            _actionButton(
              Icons.add_circle_outline_rounded,
              _addNumber,
              scoreColors.goodContainer,
              scoreColors.onGoodContainer,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            _numButton(context, '7'),
            _numButton(context, '8'),
            _numButton(context, '9'),
            _actionButton(
              Icons.remove_circle_outline_rounded,
              _removeLastNumber,
              colorScheme.errorContainer,
              colorScheme.onErrorContainer,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            _actionButton(
              Icons.clear_all_rounded,
              _onClear,
              colorScheme.surfaceContainerHighest,
              colorScheme.onSurfaceVariant,
            ),
            _numButton(context, '0'),
            const Expanded(flex: 2, child: SizedBox.shrink()),
          ],
        ),
      ],
    );
  }

  Widget _numButton(BuildContext context, String digit) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: FilledButton.tonal(
          onPressed: () => _onDigit(digit),
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.surfaceContainerHigh,
            foregroundColor: colorScheme.onSurface,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            digit,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionButton(
    IconData icon,
    VoidCallback onTap,
    Color bgColor,
    Color fgColor,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: FilledButton.tonal(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: bgColor,
            foregroundColor: fgColor,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Icon(icon, size: 24),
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

  @override
  void initState() {
    super.initState();
    _isOkeyFinish = widget.allPlayers.any(
      (p) => p.scores.any(
        (s) =>
            s.roundNumber == widget.currentRound &&
            s.type == ScoreType.okeyAtarakBitti,
      ),
    );
    _isEldenFinish = widget.allPlayers.any(
      (p) => p.scores.any(
        (s) =>
            s.roundNumber == widget.currentRound &&
            s.type == ScoreType.eldenBitti,
      ),
    );
  }

  void _addScore(
    ScoreType type, {
    int? manualPoints,
    String? causedByPlayerId,
    bool isCauserCiftli = false,
  }) {
    final points = manualPoints ?? type.defaultPoints;
    final isCiftli =
        type == ScoreType.eldeKalanTaslar && widget.player.isCiftliGidiyor;
    final isOkey = !type.isFinishType && (_isOkeyFinish || _isEldenFinish);

    final entry = ScoreEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      points: points,
      isCiftli: isCiftli,
      isOkeyFinish: isOkey,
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
                          p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      title: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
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
      final isCauserCiftli = causer.isCiftliGidiyor;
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
                  'Taş Hesaplama Yöntemi',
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
                      'Hesap Makinesi',
                      style: TextStyle(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      'Taşları tek tek girin, otomatik toplanır',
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
                    title: const Text(
                      'Direkt Giriş',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text('Toplam puanı kendiniz yazın'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.pop(sheetCtx, 'manual'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (choice == null) return;

      if (choice == 'calculator') {
        if (!mounted) return;
        final calcResult = await CalculatorDialog.show(
          context,
          title: 'Kalan Taşları Hesapla',
        );
        if (calcResult != null && mounted) {
          _addScore(type, manualPoints: calcResult);
        }
      } else {
        if (!mounted) return;
        await _showDirectInput(type);
      }
    } else {
      if (!mounted) return;
      await _showDirectInput(type);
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
          decoration: const InputDecoration(
            hintText: 'Puan giriniz',
            suffixText: 'puan',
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
                    widget.player.name.isNotEmpty
                        ? widget.player.name[0].toUpperCase()
                        : '?',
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
                        'Puan: ${widget.player.totalScore} • ${Localization.t('game.round', args: [widget.currentRound])}',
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
                        Text(
                          'Çiftli Gidiyor — Taş puanı ×2 uygulanacak',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scoreColors.onWarningContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // BİTİRME bölümü
            _buildSectionHeader(context, 'BİTİRME'),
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
            _buildSectionHeader(context, 'CEZA'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  selected: _isOkeyFinish,
                  label: const Text('Rakip Okey Attı (×2)'),
                  selectedColor: scoreColors.warningContainer,
                  checkmarkColor: scoreColors.onWarningContainer,
                  labelStyle: TextStyle(
                    color: _isOkeyFinish
                        ? scoreColors.onWarningContainer
                        : colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (v) => setState(() {
                    _isOkeyFinish = v;
                    if (v) _isEldenFinish = false;
                  }),
                ),
                FilterChip(
                  selected: _isEldenFinish,
                  label: const Text('Rakip Elden Bitti (×2)'),
                  selectedColor: colorScheme.secondaryContainer,
                  checkmarkColor: colorScheme.onSecondaryContainer,
                  labelStyle: TextStyle(
                    color: _isEldenFinish
                        ? colorScheme.onSecondaryContainer
                        : colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (v) => setState(() {
                    _isEldenFinish = v;
                    if (v) _isOkeyFinish = false;
                  }),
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
            _buildSectionHeader(context, 'MANUEL GİRİŞ'),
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
    final isNegative = type.defaultPoints < 0;
    final isFinish = type.isFinishType;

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
                              ? 'Hesap makinesi veya direkt giriş'
                              : 'Puanı manuel giriniz')
                          : (isFinish
                              ? '${isNegative ? "" : "+"}${type.defaultPoints} puan • ${Localization.t('game.points_with_win')}'
                              : '${isNegative ? "" : "+"}${type.defaultPoints} puan'),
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
