// From Uiverse.io by solowzrd - https://uiverse.io/solowzrd/wet-lionfish-63
// Neo Tokyo Grid pattern, adapted from the NEONPLAY website to Flutter:
// a fixed grid of glowing A-Z letters (64px cells) behind the content,
// neon blue with a few pink letters, exactly like the site background.
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class NeoTokyoBackground extends StatelessWidget {
  const NeoTokyoBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.background),
        const CustomPaint(painter: _NeoTokyoGridPainter()),
        child,
      ],
    );
  }
}

class _NeoTokyoGridPainter extends CustomPainter {
  const _NeoTokyoGridPainter();

  static const double _cell = 64;
  static const String _chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  @override
  void paint(Canvas canvas, Size size) {
    final columns = (size.width / _cell).ceil();
    final rows = (size.height / _cell).ceil();

    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final index = row * columns + column;
        final isPink = index % 17 == 8;
        final color = isPink
            ? AppColors.accent2.withValues(alpha: 0.35)
            : AppColors.accent.withValues(alpha: 0.40);

        final painter = TextPainter(
          text: TextSpan(
            text: _chars[index % _chars.length],
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 32,
              color: color,
              shadows: [
                Shadow(color: color.withValues(alpha: 0.8), blurRadius: 8),
              ],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        painter.paint(
          canvas,
          Offset(
            column * _cell + (_cell - painter.width) / 2,
            row * _cell + (_cell - painter.height) / 2,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
