import 'package:flutter/material.dart';
import '../ui/theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final a = Curves.easeOutCubic.transform((_c.value / 0.5).clamp(0.0, 1.0));
          final b = Curves.easeInOutCubic.transform(((_c.value - 0.45) / 0.4).clamp(0.0, 1.0));
          final out = ((_c.value - 0.85) / 0.15).clamp(0.0, 1.0);
          return Opacity(
            opacity: 1 - out,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.scale(
                    scale: 0.6 + a * 0.4,
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [LumoColors.lime, Color(0xFF7FC23A)]),
                        boxShadow: [BoxShadow(color: LumoColors.lime.withValues(alpha: 0.45 * a), blurRadius: 50, spreadRadius: 4)],
                      ),
                      child: const Center(child: Text('L', style: TextStyle(color: LumoColors.bg, fontSize: 48, fontWeight: FontWeight.w800, letterSpacing: -2))),
                    ),
                  ),
                  const SizedBox(height: 26),
                  ClipRect(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: b,
                      child: const Text('lumo', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -1.4, color: LumoColors.ink)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Opacity(opacity: b, child: Text('money, made light', style: LumoText.label.copyWith(fontSize: 13))),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
