import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

/// Card padrão do painel: superfície escura, cantos arredondados,
/// borda sutil de 1px.
class HgCard extends StatelessWidget {
  const HgCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderColor,
    this.radius = 20,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsetsGeometry? margin;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: HgColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? HgColors.border),
      ),
      child: child,
    );
  }
}

/// Pontinho de status (ok / alerta / erro).
class StatusDot extends StatelessWidget {
  const StatusDot(this.color, {super.key, this.size = 8});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Mascote pixel-art "HG" desenhado em código (sem assets de terceiros).
class MascotHg extends StatelessWidget {
  const MascotHg({super.key, this.size = 96});
  final double size;

  static const List<String> _grid = [
    '.....y......',
    '......y.....',
    '.yyyyyyyyyy.',
    'yyyyyyyyyyyy',
    'yykkyyyykkyy',
    'yykwyyyykwyy',
    'yyyyyyyyyyyy',
    'yykkkkkkkkyy',
    'yyyyyyyyyyyy',
    '.yyyyyyyyyy.',
    '..yy....yy..',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = <String, Color>{
      'y': HgColors.neon,
      'k': const Color(0xFF111111),
      'w': Colors.white,
    };
    return CustomPaint(
      size: Size.square(size),
      painter: _PixelPainter(_grid, colors),
    );
  }
}

class _PixelPainter extends CustomPainter {
  _PixelPainter(this.rows, this.colors);
  final List<String> rows;
  final Map<String, Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final cols = rows.first.length;
    final cell = size.width / cols;
    final paint = Paint();
    for (var r = 0; r < rows.length; r++) {
      for (var c = 0; c < rows[r].length; c++) {
        final ch = rows[r][c];
        if (ch == '.') continue;
        final color = colors[ch];
        if (color == null) continue;
        paint.color = color;
        canvas.drawRect(
          Rect.fromLTWH(c * cell, r * cell * (size.height / (rows.length * cell)),
              cell + 0.5, size.height / rows.length + 0.5),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Estado vazio honesto.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: HgColors.textSecondary),
            const SizedBox(height: 12),
            Text(title,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: HgColors.textSecondary, height: 1.4),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// Estado de erro com tentar de novo.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.error_outline,
      title: 'Não foi possível carregar',
      message: message,
      action: onRetry != null
          ? OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar de novo'),
            )
          : null,
    );
  }
}

/// Skeleton simples de carregamento.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.height = 16, this.width});
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: HgColors.surfaceAlt,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

/// Faixa de aviso (ex.: dados de leitura anterior/offline).
class NoticeBar extends StatelessWidget {
  const NoticeBar(this.text, {super.key, this.color = HgColors.warn});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
