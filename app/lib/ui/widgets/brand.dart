import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The app logo: a small stack of cards with a question mark on the top one,
/// a nod to the app's name (just another quiz app). Same motif as the launcher icon.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final card = size * 0.75;
    final radius = BorderRadius.circular(card * 0.23);
    Widget tile(double left, double top, double degrees, Color color, [Widget? child]) => Positioned(
          left: size * left,
          top: size * top,
          child: Transform.rotate(
            angle: degrees * math.pi / 180,
            child: Container(
              width: card,
              height: card,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color, borderRadius: radius),
              child: child,
            ),
          ),
        );

    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          tile(0.23, 0, 8, p.rule),
          tile(0.13, 0.10, 4, p.brass),
          tile(
            0.03,
            0.21,
            0,
            p.ink,
            Text(
              '?',
              style: TextStyle(
                fontFamily: serif,
                fontWeight: FontWeight.w600,
                fontSize: size * 0.52,
                height: 1,
                color: p.paper,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The app name set in the display serif, on one line. It shrinks on narrow screens
/// instead of breaking at the hyphen of "Quiz-App".
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, required this.title, this.fontSize = 34});

  final String title;
  final double fontSize;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(title, maxLines: 1, style: context.text.displaySmall!.copyWith(fontSize: fontSize, height: 1.1)),
      );
}
