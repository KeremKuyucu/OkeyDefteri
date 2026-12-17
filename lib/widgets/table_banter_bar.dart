import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../services/localization_service.dart';
import '../services/settings_service.dart';

/// Masa Muhabbeti / Canlı Spiker Bandı
class TableBanterBar extends StatefulWidget {
  final List<Player> players;
  final int roundNumber;
  final String? spotlightPlayerId;

  const TableBanterBar({
    super.key,
    required this.players,
    required this.roundNumber,
    this.spotlightPlayerId,
  });

  @override
  State<TableBanterBar> createState() => _TableBanterBarState();
}

class _TableBanterBarState extends State<TableBanterBar> {
  int _currentIndex = 0;
  double _slideDirection = 1.0;

  @override
  void initState() {
    super.initState();
    _pickSpotlightPlayer();
  }

  @override
  void didUpdateWidget(covariant TableBanterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roundNumber != widget.roundNumber ||
        oldWidget.spotlightPlayerId != widget.spotlightPlayerId) {
      _pickSpotlightPlayer();
    }
  }

  void _pickSpotlightPlayer() {
    if (widget.players.isEmpty) return;

    if (widget.spotlightPlayerId != null) {
      final idx =
          widget.players.indexWhere((p) => p.id == widget.spotlightPlayerId);
      if (idx != -1) {
        setState(() => _currentIndex = idx);
        return;
      }
    }

    int bestIdx = 0;
    if (widget.roundNumber > 1) {
      for (int i = 0; i < widget.players.length; i++) {
        final p = widget.players[i];
        if (p.scores.any((s) =>
            s.roundNumber == widget.roundNumber - 1 && s.type.isFinishType)) {
          bestIdx = i;
          break;
        }
      }
    } else {
      bestIdx = widget.roundNumber % widget.players.length;
    }

    setState(() => _currentIndex = bestIdx.clamp(0, widget.players.length - 1));
  }

  void _cycleNext() {
    if (widget.players.isEmpty) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrate();
    setState(() {
      _slideDirection = 1.0;
      _currentIndex = (_currentIndex + 1) % widget.players.length;
    });
  }

  void _cyclePrev() {
    if (widget.players.isEmpty) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrate();
    setState(() {
      _slideDirection = -1.0;
      _currentIndex =
          (_currentIndex - 1 + widget.players.length) % widget.players.length;
    });
  }

  void _showBanterPopup(BuildContext context) {
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrate();

    showDialog<void>(
      context: context,
      builder: (ctx) => _BanterDialog(
        players: widget.players,
        roundNumber: widget.roundNumber,
        initialIndex: _currentIndex,
        onIndexChanged: (newIdx) {
          setState(() => _currentIndex = newIdx);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!SettingsService.getToxicNicknamesEnabled()) {
      return const SizedBox.shrink();
    }
    if (widget.players.isEmpty) return const SizedBox.shrink();

    final safeIndex = _currentIndex.clamp(0, widget.players.length - 1);
    final player = widget.players[safeIndex];
    final quote = player.getNickname(widget.players, widget.roundNumber);

    if (quote.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: GestureDetector(
        onHorizontalDragEnd: (details) {
          final vx = details.primaryVelocity ?? 0;
          if (vx < -100) {
            _cycleNext();
          } else if (vx > 100) {
            _cyclePrev();
          }
        },
        behavior: HitTestBehavior.opaque,
        child: Card.filled(
          color: colorScheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _showBanterPopup(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: Offset(0.06 * _slideDirection, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: Row(
                  key: ValueKey<String>(
                    '${player.id}_${widget.roundNumber}_$quote',
                  ),
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: colorScheme.tertiaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.mic_rounded,
                        size: 14,
                        color: colorScheme.onTertiaryContainer,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${player.name}: ',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        quote,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface,
                          fontStyle: FontStyle.italic,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.open_in_full_rounded,
                      size: 14,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BanterDialog extends StatefulWidget {
  final List<Player> players;
  final int roundNumber;
  final int initialIndex;
  final ValueChanged<int> onIndexChanged;

  const _BanterDialog({
    required this.players,
    required this.roundNumber,
    required this.initialIndex,
    required this.onIndexChanged,
  });

  @override
  State<_BanterDialog> createState() => _BanterDialogState();
}

class _BanterDialogState extends State<_BanterDialog> {
  late PageController _pageController;
  late int _currentPage;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    if (page < 0 || page >= widget.players.length) return;
    AudioVibrationService.playClickSound();
    AudioVibrationService.vibrate();
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Dialog(
      backgroundColor: colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colorScheme.tertiaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.mic_rounded,
                    size: 18,
                    color: colorScheme.onTertiaryContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    Localization.t('game.table_banter'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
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
            SizedBox(
              height: 180,
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.players.length,
                onPageChanged: (page) {
                  setState(() => _currentPage = page);
                  widget.onIndexChanged(page);
                },
                itemBuilder: (context, index) {
                  final player = widget.players[index];
                  final quote =
                      player.getNickname(widget.players, widget.roundNumber);

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: colorScheme.primaryContainer,
                            foregroundColor: colorScheme.onPrimaryContainer,
                            child: Text(
                              player.name.isNotEmpty
                                  ? player.name[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            player.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Center(
                            child: SingleChildScrollView(
                              child: Text(
                                quote.isNotEmpty ? quote : '...',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurface,
                                  height: 1.45,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton.filledTonal(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed:
                      _currentPage > 0 ? () => _goTo(_currentPage - 1) : null,
                ),
                Row(
                  children: List.generate(widget.players.length, (idx) {
                    final isCurrent = idx == _currentPage;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: isCurrent ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? colorScheme.primary
                            : colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
                IconButton.filledTonal(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: _currentPage < widget.players.length - 1
                      ? () => _goTo(_currentPage + 1)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
