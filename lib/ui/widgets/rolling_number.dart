import 'package:flutter/material.dart';

/// Renders a string where every digit rolls vertically to its new value.
class RollingText extends StatelessWidget {
  const RollingText(this.text, {super.key, required this.style, this.duration = const Duration(milliseconds: 900)});
  final String text;
  final TextStyle style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final chars = text.split('');
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < chars.length; i++)
          _isDigit(chars[i])
              ? _Digit(
                  key: ValueKey('d${chars.length - i}'),
                  value: int.parse(chars[i]),
                  style: style,
                  duration: duration + Duration(milliseconds: 40 * i),
                )
              : Text(chars[i], style: style),
      ],
    );
  }

  static bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
}

class _Digit extends StatelessWidget {
  const _Digit({super.key, required this.value, required this.style, required this.duration});
  final int value;
  final TextStyle style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final tp = TextPainter(text: TextSpan(text: '8', style: style), textDirection: TextDirection.ltr)..layout();
    final h = tp.height;
    final w = tp.width;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) {
        return SizedBox(
          width: w,
          height: h,
          child: ClipRect(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: -v * h,
                  child: Column(
                    children: [for (var n = 0; n < 10; n++) SizedBox(height: h, child: Center(child: Text('$n', style: style)))],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
