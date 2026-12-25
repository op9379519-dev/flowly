import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

class FlowlyLogoMark extends StatelessWidget {
  const FlowlyLogoMark({super.key, this.size = 44, this.showBadge = true});

  final double size;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final wave = CustomPaint(
      size: Size.square(showBadge ? size * 0.68 : size),
      painter: _FlowWavePainter(),
    );
    if (!showBadge) return wave;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: size * 0.35,
            offset: Offset(0, size * 0.14),
          ),
        ],
      ),
      child: Center(child: wave),
    );
  }
}

class _FlowWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h / 2;

    Path buildWave(double yOff, double amp, double phase) {
      final path = Path();
      const steps = 40;
      final startX = w * 0.12;
      final span = w * 0.76;
      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final x = startX + span * t;
        final y = cy + yOff - math.sin(t * math.pi * 2 + phase) * amp;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      return path;
    }

    final lowerPaint = Paint()
      ..color = AppColors.accentSoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.095
      ..strokeCap = StrokeCap.round;

    final upperPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.13
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(buildWave(h * 0.15, h * 0.11, 0.35), lowerPaint);
    canvas.drawPath(buildWave(-h * 0.08, h * 0.13, -0.15), upperPaint);

    final dotPaint = Paint()..color = AppColors.accentSoft;
    canvas.drawCircle(Offset(w * 0.80, h * 0.22), w * 0.058, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
