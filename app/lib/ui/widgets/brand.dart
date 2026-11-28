import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Text followed by a brass full stop, the recurring detail of the brand ("Quizduell.", "Gewonnen.").
class DotText extends StatelessWidget {
  const DotText(this.text, {super.key, this.style, this.textAlign});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(text: text, children: [
        TextSpan(text: '.', style: TextStyle(color: context.palette.brass)),
      ]),
      style: style,
      textAlign: textAlign,
    );
  }
}

/// The app logo: a serif "Q" with a brass dot on an ink tile. Same motif as the launcher icon.
/// In dark mode the tile turns paper colored so it stays visible.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: p.ink, borderRadius: BorderRadius.circular(size * 0.26)),
      alignment: Alignment.center,
      child: Text.rich(
        TextSpan(text: 'Q', children: [TextSpan(text: '.', style: TextStyle(color: p.brass))]),
        style: TextStyle(
          fontFamily: serif,
          fontWeight: FontWeight.w600,
          fontSize: size * 0.62,
          height: 1,
          color: p.paper,
        ),
      ),
    );
  }
}

/// "Quizduell." set in the display serif.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, required this.title, this.fontSize = 34});

  final String title;
  final double fontSize;

  @override
  Widget build(BuildContext context) =>
      DotText(title, style: context.text.displaySmall!.copyWith(fontSize: fontSize));
}
