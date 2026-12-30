/// Gráficos feitos à mão (CustomPaint) — sem bibliotecas pesadas.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../widgets/common.dart';

/// Gráfico de barras verticais finas (estilo da referência).
class HgBarChart extends StatelessWidget {
  const HgBarChart({
    super.key,
    required this.values,
    this.color = HgColors.neon,
    this.height = 96,
  });

  final List<double> values;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(
          child: Text(
            'Sem dados ainda',
            style: TextStyle(color: HgColors.textSecondary, fontSize: 12),
          ),
        ),
      );
    }
    return SizedBox(
      height: height,
      child: CustomPaint(
        size: Size.infinite,
        painter: _BarsPainter(values, color),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.values, this.color);
  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final max = values.reduce((a, b) => a > b ? a : b);
    if (max <= 0) return;
    final n = values.length;
    final gap = n > 1 ? math.min(4.0, size.width / (n * 6)) : 0.0;
    final barW = (size.width - gap * (n - 1)) / n;
    final paint = Paint()..color = color;
    for (var i = 0; i < n; i++) {
      final h = size.height * (values[i] / max).clamp(0.02, 1.0);
      final x = i * (barW + gap);
      final rect = Rect.fromLTWH(
        x,
        size.height - h,
        math.max(2.0, barW),
        h,
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(rect,
            topLeft: const Radius.circular(2),
            topRight: const Radius.circular(2)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarsPainter old) =>
      old.values != values || old.color != color;
}

/// Pizza (setores) simples com paleta própria sobre o preto.
class HgPieChart extends StatelessWidget {
  const HgPieChart({super.key, required this.segments, this.size = 120});
  final List<HgPieSegment> segments;
  final double size;

  static const palette = <Color>[
    HgColors.neon,
    Color(0xFF22C55E),
    Color(0xFF2456D6),
    Color(0xFFEC4899),
    Color(0xFFA78BFA),
    Color(0xFFF59E0B),
    Color(0xFF14B8A6),
    Color(0xFFEF4444),
  ];

  @override
  Widget build(BuildContext context) {
    if (segments.isEmpty) {
      return const Text(
        'Sem dados ainda',
        style: TextStyle(color: HgColors.textSecondary, fontSize: 12),
      );
    }
    final total = segments.fold<int>(0, (a, s) => a + s.value);
    if (total == 0) {
      return const Text(
        'Sem dados ainda',
        style: TextStyle(color: HgColors.textSecondary, fontSize: 12),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        size: Size.square(size),
        painter: _PiePainter(segments, total),
      ),
    );
  }
}

class HgPieSegment {
  const HgPieSegment(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;
}

class _PiePainter extends CustomPainter {
  _PiePainter(this.segments, this.total);
  final List<HgPieSegment> segments;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const startAngle = -math.pi / 2;
    var angle = startAngle;
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    for (final s in segments) {
      if (s.value <= 0) continue;
      final sweep = 2 * math.pi * (s.value / total);
      paint.color = s.color;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), angle,
          sweep, true, paint);
      angle += sweep;
    }
    // Furo central (donut) para o estilo premium.
    final hole = Paint()..color = HgColors.surface;
    canvas.drawCircle(center, radius * 0.55, hole);
  }

  @override
  bool shouldRepaint(covariant _PiePainter old) =>
      old.segments != segments || old.total != total;
}

/// Legenda da pizza.
class PieLegend extends StatelessWidget {
  const PieLegend({super.key, required this.segments});
  final List<HgPieSegment> segments;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final s in segments)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                StatusDot(s.color, size: 9),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${s.value}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: HgColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
