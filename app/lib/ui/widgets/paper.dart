import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Warm paper with a faint dot grid, like a page from a squared notebook.
/// Wrap a Scaffold with a transparent background in it.
class Paper extends StatelessWidget {
  const Paper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return CustomPaint(
      painter: _DotGridPainter(background: p.paper, dot: p.ink.withValues(alpha: 0.07)),
      child: child,
    );
  }
}

class _DotGridPainter extends CustomPainter {
  _DotGridPainter({required this.background, required this.dot});

  final Color background;
  final Color dot;
  static const _spacing = 22.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final paint = Paint()..color = dot;
    for (var y = _spacing / 2; y < size.height; y += _spacing) {
      for (var x = _spacing / 2; x < size.width; x += _spacing) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter old) => old.background != background || old.dot != dot;
}
