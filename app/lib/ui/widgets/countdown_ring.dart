import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Round countdown. The ring turns brass in the last ten seconds and red in the last five.
class CountdownRing extends StatelessWidget {
  const CountdownRing({super.key, required this.remaining, required this.total, this.size = 76});

  final Duration remaining;
  final Duration total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final seconds = (remaining.inMilliseconds / 1000).ceil();
    final fraction = total.inMilliseconds == 0 ? 0.0 : remaining.inMilliseconds / total.inMilliseconds;
    final color = seconds <= 5
        ? p.wrong
        : seconds <= 10
            ? p.brass
            : p.ink;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(fraction: fraction.clamp(0, 1), color: color, track: p.rule),
        child: Center(
          child: Text(
            '$seconds',
            style: TextStyle(
              fontFamily: serif,
              fontWeight: FontWeight.w600,
              fontSize: size * 0.4,
              height: 1,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.fraction, required this.color, required this.track});

  final double fraction;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 5.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(rect, 0, math.pi * 2, false, Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * fraction, false, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction || old.color != color || old.track != track;
}
