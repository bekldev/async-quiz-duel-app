import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../theme.dart';

/// Round seal with the final score, like a stamp on a certificate. Settles in with a small turn.
class ResultSeal extends StatelessWidget {
  const ResultSeal({super.key, required this.result, required this.myScore, required this.opponentScore});

  final GameResult? result;
  final int myScore;
  final int opponentScore;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = switch (result) {
      GameResult.won => p.brass,
      GameResult.lost => p.inkMuted,
      _ => p.ink,
    };
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.rotate(
        angle: (1 - t) * -0.35,
        child: Transform.scale(scale: 0.6 + 0.4 * t, child: Opacity(opacity: t.clamp(0, 1), child: child)),
      ),
      child: SizedBox.square(
        dimension: 156,
        child: CustomPaint(
          painter: _SealPainter(color: color),
          child: Center(
            child: Text(
              '$myScore : $opponentScore',
              style: TextStyle(fontFamily: serif, fontWeight: FontWeight.w600, fontSize: 36, color: p.ink),
            ),
          ),
        ),
      ),
    );
  }
}

class _SealPainter extends CustomPainter {
  _SealPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius - 2, line..strokeWidth = 2.5);
    canvas.drawCircle(center, radius - 12, line..strokeWidth = 1);
    // A ring of small dots between the two circles.
    final dot = Paint()..color = color;
    const count = 36;
    for (var i = 0; i < count; i++) {
      final a = i * math.pi * 2 / count;
      canvas.drawCircle(center + Offset(math.cos(a), math.sin(a)) * (radius - 7), 1.3, dot);
    }
  }

  @override
  bool shouldRepaint(_SealPainter old) => old.color != color;
}
