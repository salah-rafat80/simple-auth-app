// Premium network background: a subtle blueprint grid with soft
// radar rings in the top corner. Grid-pattern style adapted from
// Uiverse.io grid backgrounds, recoloured to the network theme.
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
        const CustomPaint(painter: _NetworkGridPainter()),
        child,
      ],
    );
  }
}

class _NetworkGridPainter extends CustomPainter {
  const _NetworkGridPainter();

  static const double _cell = 44;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.055)
      ..strokeWidth = 1;
    for (var x = 0.0; x <= size.width; x += _cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y <= size.height; y += _cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final center = Offset(size.width * 0.92, size.height * 0.04);
    for (var i = 1; i <= 4; i++) {
      final ringPaint = Paint()
        ..color = AppColors.accent2.withValues(alpha: 0.10 - i * 0.018)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawCircle(center, i * 64.0, ringPaint);
    }
    canvas.drawCircle(
      center,
      4,
      Paint()..color = AppColors.accent2.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
