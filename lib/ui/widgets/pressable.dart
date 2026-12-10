import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Springy press feedback with a light haptic tick.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.94, this.haptic = true});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 120), reverseDuration: const Duration(milliseconds: 380));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _down(TapDownDetails _) {
    if (widget.haptic) HapticFeedback.selectionClick();
    _c.forward();
  }

  void _up([Object? _]) => _c.reverse();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : _down,
      onTapUp: widget.onTap == null ? null : _up,
      onTapCancel: widget.onTap == null ? null : _up,
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.status == AnimationStatus.reverse ? Curves.elasticOut.transform(_c.value) : Curves.easeOut.transform(_c.value);
          return Transform.scale(scale: 1 - (1 - widget.scale) * t, child: child);
        },
        child: widget.child,
      ),
    );
  }
}
