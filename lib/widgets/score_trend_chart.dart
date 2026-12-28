import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../services/localization_service.dart';
import '../theme/app_theme.dart';

class ScoreTrendChart extends StatelessWidget {
  final Game game;

  const ScoreTrendChart({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    final hasAnyScore = game.allPlayers.any((p) => p.scores.isNotEmpty);
    if (!hasAnyScore) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    var maxRound = game.currentRound;
    for (final p in game.allPlayers) {
      for (final s in p.scores) {
        if (s.roundNumber > maxRound) maxRound = s.roundNumber;
      }
    }
    if (maxRound < 1) maxRound = 1;

    final series = _buildSeries(colorScheme, scoreColors, maxRound);

    return Card.filled(
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: series.map((s) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: s.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        s.label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 180,
              width: double.infinity,
              child: CustomPaint(
                painter: _ScoreTrendPainter(
                  series: series,
                  maxRound: maxRound,
                  gridColor: colorScheme.outlineVariant,
                  labelColor: colorScheme.onSurfaceVariant,
                  roundLabelBuilder: (r) => Localization.t(
                    'stats.round_short',
                    args: [r],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_TrendSeries> _buildSeries(
    ColorScheme colorScheme,
    OkeyScoreColors scoreColors,
    int maxRound,
  ) {
    if (game.isAmericanoSolo) {
      final colors = [
        colorScheme.primary,
        colorScheme.tertiary,
        colorScheme.secondary,
        scoreColors.warning,
      ];
      return [
        for (int i = 0; i < game.allPlayers.length; i++)
          _TrendSeries(
            label: game.allPlayers[i].name,
            color: colors[i % colors.length],
            points: _cumulativeForPlayers([game.allPlayers[i]], maxRound),
          ),
      ];
    }

    return [
      _TrendSeries(
        label: game.team1.name,
        color: colorScheme.primary,
        points: _cumulativeForPlayers(
          [game.team1.player1, game.team1.player2],
          maxRound,
        ),
      ),
      _TrendSeries(
        label: game.team2.name,
        color: colorScheme.tertiary,
        points: _cumulativeForPlayers(
          [game.team2.player1, game.team2.player2],
          maxRound,
        ),
      ),
    ];
  }

  List<double> _cumulativeForPlayers(List<Player> players, int maxRound) {
    final values = <double>[];
    var running = 0;
    for (int round = 1; round <= maxRound; round++) {
      for (final p in players) {
        for (final s in p.scores) {
          if (s.roundNumber == round) {
            running += s.effectivePoints;
          }
        }
      }
      values.add(running.toDouble());
    }
    return values;
  }
}

class _TrendSeries {
  final String label;
  final Color color;
  final List<double> points;

  const _TrendSeries({
    required this.label,
    required this.color,
    required this.points,
  });
}

class _ScoreTrendPainter extends CustomPainter {
  final List<_TrendSeries> series;
  final int maxRound;
  final Color gridColor;
  final Color labelColor;
  final String Function(int round) roundLabelBuilder;

  _ScoreTrendPainter({
    required this.series,
    required this.maxRound,
    required this.gridColor,
    required this.labelColor,
    required this.roundLabelBuilder,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty) return;

    double minVal = 0;
    double maxVal = 0;
    for (final s in series) {
      for (final v in s.points) {
        if (v < minVal) minVal = v;
        if (v > maxVal) maxVal = v;
      }
    }
    if (minVal == maxVal) {
      minVal -= 10;
      maxVal += 10;
    } else {
      final pad = (maxVal - minVal) * 0.12;
      minVal -= pad;
      maxVal += pad;
    }

    const double leftMargin = 42;
    const double rightMargin = 12;
    const double topMargin = 10;
    const double bottomMargin = 24;

    final chartWidth = math.max(1.0, size.width - leftMargin - rightMargin);
    final chartHeight = math.max(1.0, size.height - topMargin - bottomMargin);

    double yFor(double value) {
      final t = (value - minVal) / (maxVal - minVal);
      return topMargin + chartHeight * (1 - t);
    }

    double xFor(int index) {
      if (maxRound <= 1) return leftMargin + chartWidth / 2;
      return leftMargin + (index / (maxRound - 1)) * chartWidth;
    }

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.6)
      ..strokeWidth = 1;

    // Yatay kılavuzlar (min, orta, max)
    final gridValues = [minVal, (minVal + maxVal) / 2, maxVal];
    for (final gv in gridValues) {
      final y = yFor(gv);
      canvas.drawLine(
        Offset(leftMargin, y),
        Offset(leftMargin + chartWidth, y),
        gridPaint,
      );
      _drawText(
        canvas,
        gv.round().toString(),
        Offset(leftMargin - 6, y),
        alignRight: true,
        centerVertically: true,
      );
    }

    // Sıfır referans çizgisi
    if (minVal < 0 && maxVal > 0) {
      final zeroY = yFor(0);
      final zeroPaint = Paint()
        ..color = labelColor.withValues(alpha: 0.45)
        ..strokeWidth = 1.2;
      canvas.drawLine(
        Offset(leftMargin, zeroY),
        Offset(leftMargin + chartWidth, zeroY),
        zeroPaint,
      );
    }

    // Alt X ekseni tur etiketleri
    final step = maxRound > 6 ? (maxRound / 5).ceil() : 1;
    for (int i = 0; i < maxRound; i++) {
      final roundNum = i + 1;
      if (roundNum == 1 || roundNum == maxRound || roundNum % step == 0) {
        _drawText(
          canvas,
          roundLabelBuilder(roundNum),
          Offset(xFor(i), topMargin + chartHeight + 6),
          centerHorizontally: true,
        );
      }
    }

    // Seriler
    for (final s in series) {
      if (s.points.isEmpty) continue;
      final linePaint = Paint()
        ..color = s.color
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path();
      for (int i = 0; i < s.points.length; i++) {
        final pt = Offset(xFor(i), yFor(s.points[i]));
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(path, linePaint);

      final dotPaint = Paint()
        ..color = s.color
        ..style = PaintingStyle.fill;
      for (int i = 0; i < s.points.length; i++) {
        final pt = Offset(xFor(i), yFor(s.points[i]));
        canvas.drawCircle(pt, 3.6, dotPaint);
      }
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset anchor, {
    bool alignRight = false,
    bool centerHorizontally = false,
    bool centerVertically = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: labelColor,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          fontFeatures: AppTheme.tabularFigures,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    var dx = anchor.dx;
    var dy = anchor.dy;
    if (alignRight) dx -= painter.width;
    if (centerHorizontally) dx -= painter.width / 2;
    if (centerVertically) dy -= painter.height / 2;
    painter.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(covariant _ScoreTrendPainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.maxRound != maxRound ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.labelColor != labelColor;
  }
}
