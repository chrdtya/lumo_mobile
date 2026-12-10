import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../ui/theme.dart';
import '../ui/widgets/pressable.dart';

/// Unlock screen. Demo PIN: 123456.
class PinScreen extends StatefulWidget {
  const PinScreen({super.key, required this.onUnlocked, this.title = 'Welcome back, Radit', this.subtitle = 'Enter your 6-digit PIN', this.pin = '123456'});
  final VoidCallback onUnlocked;
  final String title;
  final String subtitle;
  final String pin;

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> with TickerProviderStateMixin {
  String _entry = '';
  bool _error = false;
  bool _success = false;
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
  late final AnimationController _ok = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  late final AnimationController _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

  @override
  void dispose() {
    _shake.dispose();
    _ok.dispose();
    _intro.dispose();
    super.dispose();
  }

  void _tap(String k) {
    if (_success) return;
    if (k.isEmpty) {
      _biometric();
      return;
    }
    if (k == '<') {
      if (_entry.isEmpty) return;
      HapticFeedback.selectionClick();
      setState(() {
        _entry = _entry.substring(0, _entry.length - 1);
        _error = false;
      });
      return;
    }
    if (_entry.length >= 6) return;
    HapticFeedback.lightImpact();
    setState(() {
      _entry += k;
      _error = false;
    });
    if (_entry.length == 6) Future.delayed(const Duration(milliseconds: 160), _check);
  }

  /// Simulated Face ID / fingerprint: fills the dots one by one, then unlocks.
  Future<void> _biometric() async {
    HapticFeedback.mediumImpact();
    setState(() {
      _entry = '';
      _error = false;
    });
    for (var i = 0; i < widget.pin.length; i++) {
      await Future.delayed(const Duration(milliseconds: 70));
      if (!mounted) return;
      HapticFeedback.selectionClick();
      setState(() => _entry += widget.pin[i]);
    }
    await Future.delayed(const Duration(milliseconds: 120));
    _check();
  }

  Future<void> _check() async {
    if (_entry == widget.pin) {
      HapticFeedback.mediumImpact();
      setState(() => _success = true);
      await _ok.forward();
      widget.onUnlocked();
    } else {
      HapticFeedback.heavyImpact();
      setState(() => _error = true);
      await _shake.forward(from: 0);
      if (mounted) setState(() => _entry = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ambient glow
          Positioned(
            top: -140,
            left: -80,
            right: -80,
            child: AnimatedBuilder(
              animation: _ok,
              builder: (context, _) => Container(
                height: 420,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    Color.lerp(LumoColors.violet, LumoColors.lime, _ok.value)!.withValues(alpha: 0.32),
                    Colors.transparent,
                  ]),
                ),
              ),
            ),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: CurvedAnimation(parent: _intro, curve: Curves.easeOut),
              child: Column(
                children: [
                  const SizedBox(height: 56),
                  AnimatedBuilder(
                    animation: _ok,
                    builder: (context, _) {
                      final t = Curves.easeOutBack.transform(_ok.value);
                      return Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: Color.lerp(LumoColors.surfaceHi, LumoColors.lime, _ok.value),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: LumoColors.line),
                        ),
                        child: Transform.scale(
                          scale: 1 + t * 0.08,
                          child: Icon(_success ? Icons.lock_open_rounded : Icons.lock_rounded, color: _success ? LumoColors.bg : LumoColors.ink, size: 30),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  Text(widget.title, style: LumoText.title),
                  const SizedBox(height: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      _error ? 'Wrong PIN, try again' : (_success ? 'Unlocked' : widget.subtitle),
                      key: ValueKey('$_error$_success'),
                      style: LumoText.label.copyWith(color: _error ? LumoColors.coral : (_success ? LumoColors.lime : LumoColors.mute), fontSize: 14),
                    ),
                  ),
                  const SizedBox(height: 40),
                  AnimatedBuilder(
                    animation: _shake,
                    builder: (context, child) {
                      final dx = math.sin(_shake.value * math.pi * 6) * 14 * (1 - _shake.value);
                      return Transform.translate(offset: Offset(dx, 0), child: child);
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [for (var i = 0; i < 6; i++) _dot(i)],
                    ),
                  ),
                  const Spacer(),
                  _Keypad(onKey: _tap),
                  const SizedBox(height: 12),
                  Text('Demo PIN · 123456', style: LumoText.label.copyWith(fontSize: 11)),
                  const SizedBox(height: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot(int i) {
    final filled = i < _entry.length;
    final color = _error ? LumoColors.coral : (_success ? LumoColors.lime : LumoColors.ink);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      // No overshooting curve here: it would lerp the shadow blur below 0 and assert.
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(horizontal: 9),
      width: filled ? 16 : 12,
      height: filled ? 16 : 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? color : Colors.transparent,
        border: Border.all(color: filled ? color : LumoColors.mute.withValues(alpha: 0.5), width: 1.5),
        boxShadow: filled ? [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 12)] : null,
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onKey});
  final ValueChanged<String> onKey;

  @override
  Widget build(BuildContext context) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'bio', '0', '<'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 14,
        crossAxisSpacing: 22,
        childAspectRatio: 1.45,
        children: [for (final k in keys) _key(k)],
      ),
    );
  }

  Widget _key(String k) {
    Widget child;
    if (k == '<') {
      child = const Icon(Icons.backspace_outlined, color: LumoColors.ink, size: 24);
    } else if (k == 'bio') {
      child = const Icon(Icons.fingerprint_rounded, color: LumoColors.lime, size: 32);
    } else {
      child = Text(k, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w400, color: LumoColors.ink));
    }
    final isDigit = k != '<' && k != 'bio';
    return Pressable(
      haptic: false,
      scale: 0.86,
      onTap: () => onKey(k == 'bio' ? '' : k),
      child: Container(
        alignment: Alignment.center,
        decoration: isDigit ? BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: LumoColors.line)) : null,
        child: child,
      ),
    );
  }
}
