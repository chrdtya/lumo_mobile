import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../theme.dart';

const double kCardRatio = 1.586;

/// A physical-feeling card: tap to flip, drag to tilt, holographic sheen follows the tilt.
class BankCard3D extends StatefulWidget {
  const BankCard3D({super.key, required this.card, this.width = 330, this.interactive = true, this.tiltable = true, this.revealNumber = false});
  final WalletCard card;
  final double width;
  final bool interactive;
  final bool tiltable;
  final bool revealNumber;

  @override
  State<BankCard3D> createState() => _BankCard3DState();
}

class _BankCard3DState extends State<BankCard3D> with TickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 750));
  late final AnimationController _settle = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  Offset _tilt = Offset.zero;
  Offset _from = Offset.zero;

  @override
  void initState() {
    super.initState();
    _settle.addListener(() {
      final t = Curves.elasticOut.transform(_settle.value);
      setState(() => _tilt = Offset.lerp(_from, Offset.zero, t)!);
    });
  }

  @override
  void dispose() {
    _flip.dispose();
    _settle.dispose();
    super.dispose();
  }

  void toggle() => _flip.status == AnimationStatus.completed || _flip.status == AnimationStatus.forward ? _flip.reverse() : _flip.forward();

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w / kCardRatio;
    final card = AnimatedBuilder(
      animation: _flip,
      builder: (context, _) {
        final f = Curves.easeInOutCubic.transform(_flip.value);
        final angle = f * math.pi;
        final showBack = angle > math.pi / 2;
        final m = Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateX(-_tilt.dy * 0.35)
          ..rotateY(angle + _tilt.dx * 0.35);
        // lift while flipping
        final lift = math.sin(f * math.pi) * 18;
        return Transform.translate(
          offset: Offset(0, -lift),
          child: Transform(
            alignment: Alignment.center,
            transform: m,
            child: Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(w * 0.06),
                boxShadow: [
                  BoxShadow(color: widget.card.colors.first.withValues(alpha: 0.35), blurRadius: 40 + lift, offset: Offset(_tilt.dx * -20, 24 + lift)),
                  const BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 10)),
                ],
              ),
              child: showBack
                  ? Transform(alignment: Alignment.center, transform: Matrix4.identity()..rotateY(math.pi), child: _Back(card: widget.card, w: w))
                  : _Front(card: widget.card, w: w, tilt: _tilt, reveal: widget.revealNumber),
            ),
          ),
        );
      },
    );
    if (!widget.interactive) return card;
    return GestureDetector(
      onTap: toggle,
      onPanStart: widget.tiltable ? (_) => _settle.stop() : null,
      onPanUpdate: !widget.tiltable ? null : (d) => setState(() {
        _tilt = Offset((_tilt.dx + d.delta.dx / w * 2).clamp(-1.0, 1.0), (_tilt.dy + d.delta.dy / h * 2).clamp(-1.0, 1.0));
      }),
      onPanEnd: !widget.tiltable
          ? null
          : (_) {
              _from = _tilt;
              _settle.forward(from: 0);
            },
      child: card,
    );
  }
}

class _Front extends StatelessWidget {
  const _Front({required this.card, required this.w, required this.tilt, required this.reveal});
  final WalletCard card;
  final double w;
  final Offset tilt;
  final bool reveal;

  @override
  Widget build(BuildContext context) {
    final dark = card.colors.first.computeLuminance() < 0.4;
    final fg = dark ? LumoColors.ink : const Color(0xFF10140A);
    final s = w / 330;
    return ClipRRect(
      borderRadius: BorderRadius.circular(w * 0.06),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: card.colors)),
            ),
          ),
          // topographic lines
          Positioned.fill(child: CustomPaint(painter: _LinesPainter(color: fg.withValues(alpha: dark ? 0.06 : 0.10)))),
          // holographic sheen that follows tilt
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(-1.2 + tilt.dx * 1.4, -1 + tilt.dy),
                  end: Alignment(1.2 + tilt.dx * 1.4, 1 + tilt.dy),
                  colors: [
                    Colors.white.withValues(alpha: 0),
                    Colors.white.withValues(alpha: 0.18 + tilt.distance * 0.12),
                    const Color(0xFF8B7CFF).withValues(alpha: 0.10 + tilt.distance * 0.1),
                    Colors.white.withValues(alpha: 0),
                  ],
                  stops: const [0.25, 0.45, 0.55, 0.75],
                ),
              ),
            ),
          ),
          if (card.frozen) Positioned.fill(child: _Frost(w: w)),
          Padding(
            padding: EdgeInsets.all(22 * s),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('lumo', style: TextStyle(color: fg, fontSize: 22 * s, fontWeight: FontWeight.w700, letterSpacing: -0.8)),
                    const Spacer(),
                    Icon(Icons.contactless_rounded, color: fg.withValues(alpha: 0.8), size: 24 * s),
                  ],
                ),
                SizedBox(height: 18 * s),
                _Chip(s: s),
                const Spacer(),
                Text(
                  reveal ? card.spaced : card.masked,
                  style: TextStyle(color: fg, fontSize: 17 * s, letterSpacing: 1.2, fontWeight: FontWeight.w500, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
                SizedBox(height: 10 * s),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('CARD HOLDER', style: TextStyle(color: fg.withValues(alpha: 0.55), fontSize: 8 * s, letterSpacing: 1.4)),
                        SizedBox(height: 2 * s),
                        Text(card.holder, style: TextStyle(color: fg, fontSize: 12 * s, fontWeight: FontWeight.w600, letterSpacing: 1)),
                      ],
                    ),
                    SizedBox(width: 22 * s),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('EXPIRES', style: TextStyle(color: fg.withValues(alpha: 0.55), fontSize: 8 * s, letterSpacing: 1.4)),
                        SizedBox(height: 2 * s),
                        Text(card.expiry, style: TextStyle(color: fg, fontSize: 12 * s, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const Spacer(),
                    _NetworkLogo(network: card.network, s: s, dark: dark),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Back extends StatelessWidget {
  const _Back({required this.card, required this.w});
  final WalletCard card;
  final double w;

  @override
  Widget build(BuildContext context) {
    final s = w / 330;
    final dark = card.colors.first.computeLuminance() < 0.4;
    final fg = dark ? LumoColors.ink : const Color(0xFF10140A);
    return ClipRRect(
      borderRadius: BorderRadius.circular(w * 0.06),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: card.colors)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 26 * s),
            Container(height: 42 * s, color: const Color(0xE6000000)),
            SizedBox(height: 18 * s),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 22 * s),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 34 * s,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        gradient: const LinearGradient(colors: [Color(0xFFEDEBE4), Color(0xFFD9D6CC)]),
                      ),
                    ),
                  ),
                  Container(
                    width: 64 * s,
                    height: 34 * s,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4)),
                    child: Text(card.cvv, style: TextStyle(color: Colors.black, fontSize: 15 * s, fontWeight: FontWeight.w700, letterSpacing: 2)),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: EdgeInsets.fromLTRB(22 * s, 0, 22 * s, 20 * s),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      'This card is issued by Lumo Digital under licence. Tap to flip back.',
                      style: TextStyle(color: fg.withValues(alpha: 0.6), fontSize: 8.5 * s, height: 1.4),
                    ),
                  ),
                  SizedBox(width: 12 * s),
                  Text('CVV', style: TextStyle(color: fg.withValues(alpha: 0.6), fontSize: 9 * s, letterSpacing: 1.4)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.s});
  final double s;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42 * s,
      height: 32 * s,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6 * s),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF6DE9A), Color(0xFFC9A24E), Color(0xFFF2D58A)]),
      ),
      child: CustomPaint(painter: _ChipLines()),
    );
  }
}

class _ChipLines extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x55704F12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height * 0.35), Offset(size.width, size.height * 0.35), p);
    canvas.drawLine(Offset(0, size.height * 0.65), Offset(size.width, size.height * 0.65), p);
    canvas.drawLine(Offset(size.width * 0.38, 0), Offset(size.width * 0.38, size.height), p);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(size.width * 0.38, size.height * 0.35, size.width * 0.3, size.height * 0.3), const Radius.circular(3)), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LinesPainter extends CustomPainter {
  _LinesPainter({required this.color});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final c = Offset(size.width * 0.95, size.height * 1.1);
    for (var i = 1; i < 14; i++) {
      canvas.drawCircle(c, i * size.width * 0.07, p);
    }
  }

  @override
  bool shouldRepaint(covariant _LinesPainter oldDelegate) => oldDelegate.color != color;
}

class _NetworkLogo extends StatelessWidget {
  const _NetworkLogo({required this.network, required this.s, required this.dark});
  final String network;
  final double s;
  final bool dark;
  @override
  Widget build(BuildContext context) {
    if (network == 'visa') {
      return Text('VISA', style: TextStyle(color: dark ? Colors.white : const Color(0xFF10140A), fontSize: 22 * s, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, letterSpacing: -0.5));
    }
    return SizedBox(
      width: 46 * s,
      height: 28 * s,
      child: Stack(
        children: [
          Positioned(left: 0, child: _dot(const Color(0xFFEB001B))),
          Positioned(right: 0, child: _dot(const Color(0xFFF79E1B).withValues(alpha: 0.9))),
        ],
      ),
    );
  }

  Widget _dot(Color c) => Container(width: 28 * s, height: 28 * s, decoration: BoxDecoration(shape: BoxShape.circle, color: c));
}

class _Frost extends StatelessWidget {
  const _Frost({required this.w});
  final double w;
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [const Color(0xFFDDF3FF).withValues(alpha: 0.55), const Color(0xFF9FD8F5).withValues(alpha: 0.35), const Color(0xFFE9F8FF).withValues(alpha: 0.6)],
        ),
      ),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: const Color(0xCC0B2533), borderRadius: BorderRadius.circular(100)),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.ac_unit_rounded, size: 16, color: Color(0xFFBFE9FF)),
              SizedBox(width: 6),
              Text('FROZEN', style: TextStyle(color: Color(0xFFBFE9FF), fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 2)),
            ],
          ),
        ),
      ),
    );
  }
}
