import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/models.dart';
import '../state/wallet.dart';
import '../ui/theme.dart';
import '../ui/widgets/pressable.dart';
import '../ui/widgets/sheet.dart';
import 'transfer_screen.dart' show SlideToConfirm;

/// Simulated QRIS flow: scan → enter amount → slide to pay → receipt.
/// No camera package is used; the scanner "finds" a demo merchant after a moment.
class QrisScreen extends StatefulWidget {
  const QrisScreen({super.key});

  @override
  State<QrisScreen> createState() => _QrisScreenState();
}

enum _Stage { scan, pay, done }

class _QrisScreenState extends State<QrisScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _line = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
  final _amount = TextEditingController();
  _Stage _stage = _Stage.scan;
  Merchant? _m;
  Timer? _auto;
  String? _error;
  double _roundUp = 0;
  double _paid = 0;
  bool _torch = false;
  Category? _cat;

  @override
  void initState() {
    super.initState();
    _auto = Timer(const Duration(milliseconds: 2600), _detect);
  }

  @override
  void dispose() {
    _auto?.cancel();
    _line.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _detect() {
    if (!mounted || _stage != _Stage.scan) return;
    _auto?.cancel();
    HapticFeedback.heavyImpact();
    setState(() {
      _m = Seed.merchants[math.Random().nextInt(Seed.merchants.length)];
      _cat = null;
      _stage = _Stage.pay;
    });
  }

  double get _value => double.tryParse(_amount.text) ?? 0;

  Future<bool> _pay() async {
    final w = WalletScope.read(context);
    FocusScope.of(context).unfocus();
    String? err;
    if (_value < 1000) {
      err = 'Minimum payment is Rp1.000';
    } else if (w.card.frozen) {
      err = '${w.card.name} is frozen';
    }
    if (err == null) {
      await Future.delayed(const Duration(milliseconds: 700));
      final r = w.payQris(_m!, _value, category: _cat);
      if (r == null) err = 'Not enough balance on ${w.card.name}';
      _roundUp = r ?? 0;
    }
    if (err != null) {
      HapticFeedback.heavyImpact();
      setState(() => _error = err);
      return false;
    }
    HapticFeedback.heavyImpact();
    setState(() {
      _paid = _value;
      _stage = _Stage.done;
    });
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _stage == _Stage.scan ? Colors.black : LumoColors.bg,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: switch (_stage) {
            _Stage.scan => _scanner(),
            _Stage.pay => _payForm(),
            _Stage.done => _receipt(),
          },
        ),
      ),
    );
  }

  Widget _scanner() {
    return LayoutBuilder(
      key: const ValueKey('scan'),
      builder: (context, cons) {
        final box = math.min(cons.maxWidth * 0.72, 300.0);
        return Stack(
          children: [
            // fake camera feed
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 1.1,
                    colors: [_torch ? const Color(0xFF3A3D44) : const Color(0xFF1E2026), Colors.black],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
              child: Row(
                children: [
                  _round(Icons.close_rounded, () => Navigator.of(context).pop()),
                  const Spacer(),
                  const Text('Scan QRIS', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  _round(_torch ? Icons.flash_on_rounded : Icons.flash_off_rounded, () => setState(() => _torch = !_torch)),
                ],
              ),
            ),
            Center(
              child: SizedBox(
                width: box,
                height: box,
                child: Stack(
                  children: [
                    CustomPaint(size: Size(box, box), painter: _CornerPainter()),
                    Center(child: Icon(Icons.qr_code_2_rounded, size: box * 0.55, color: Colors.white.withValues(alpha: 0.08))),
                    AnimatedBuilder(
                      animation: _line,
                      builder: (context, _) => Positioned(
                        top: 16 + (box - 32) * Curves.easeInOut.transform(_line.value),
                        left: 16,
                        right: 16,
                        child: Container(
                          height: 2,
                          decoration: BoxDecoration(
                            color: LumoColors.lime,
                            boxShadow: [BoxShadow(color: LumoColors.lime.withValues(alpha: 0.7), blurRadius: 14, spreadRadius: 1)],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 22,
              right: 22,
              bottom: 24,
              child: Column(
                children: [
                  const Text('Point your camera at any QRIS code', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  Text('Works at every merchant with the QRIS logo', style: LumoText.label),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(child: _pill(Icons.photo_library_outlined, 'From gallery', _detect)),
                      const SizedBox(width: 10),
                      Expanded(child: _pill(Icons.qr_code_rounded, 'My QR', () => showLumoSheet(context, const _MyQrSheet()))),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _round(IconData i, VoidCallback onTap) => Pressable(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Icon(i, size: 20),
        ),
      );

  Widget _pill(IconData i, String label, VoidCallback onTap) => Pressable(
        onTap: onTap,
        child: Container(
          height: 50,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(25)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(i, size: 18), const SizedBox(width: 8), Text(label, style: const TextStyle(fontWeight: FontWeight.w600))]),
        ),
      );

  Widget _payForm() {
    final w = WalletScope.of(context);
    final m = _m!;
    final r = w.roundUp && _value > 0 ? Wallet.roundUpOf(_value) : 0.0;
    return Padding(
      key: const ValueKey('pay'),
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 14),
      child: Column(
        children: [
          Row(
            children: [
              _round(Icons.arrow_back_rounded, () {
                setState(() => _stage = _Stage.scan);
                _auto = Timer(const Duration(milliseconds: 2600), _detect);
              }),
              const Spacer(),
              const Text('Pay merchant', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const Spacer(),
              const SizedBox(width: 44),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: LumoColors.line)),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: m.category.color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(16)),
                  child: Icon(m.category.icon, color: m.category.color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(child: Text(m.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded, size: 16, color: LumoColors.sky),
                      ]),
                      const SizedBox(height: 3),
                      Text('${m.city} · NMID ${m.nmid}', style: LumoText.label.copyWith(fontSize: 11)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
                  child: const Text('QRIS', style: TextStyle(color: Color(0xFFD7262E), fontWeight: FontWeight.w900, fontSize: 11)),
                ),
              ],
            ),
          ),
          const Spacer(),
          const Text('AMOUNT', style: LumoText.caps),
          const SizedBox(height: 8),
          IntrinsicWidth(
            child: TextField(
              controller: _amount,
              autofocus: true,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
              onChanged: (_) => setState(() => _error = null),
              style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w300, letterSpacing: -1.5),
              decoration: const InputDecoration(
                prefixText: 'Rp ',
                prefixStyle: TextStyle(fontSize: 22, color: LumoColors.mute),
                hintText: '0',
                hintStyle: TextStyle(color: LumoColors.mute),
                border: InputBorder.none,
              ),
            ),
          ),
          Text(_value > 0 ? rupiah(_value) : ' ', style: LumoText.label.copyWith(fontSize: 13)),
          const SizedBox(height: 10),
          Text(
            _error ?? (r > 0 ? '+${rupiah(r)} rounds up into ${w.pockets.first.name}' : 'From ${w.card.name} · ${rupiah(w.card.balance)}'),
            style: LumoText.label.copyWith(color: _error != null ? LumoColors.coral : (r > 0 ? LumoColors.lime : LumoColors.mute), fontSize: 13),
          ),
          const Spacer(),
          Align(alignment: Alignment.centerLeft, child: Text('CATEGORY · auto-detected from merchant', style: LumoText.caps.copyWith(fontSize: 10))),
          const SizedBox(height: 8),
          CategoryChips(value: _cat ?? m.category, onChanged: (c) => setState(() => _cat = c)),
          const SizedBox(height: 16),
          SlideToConfirm(label: 'Slide to pay', onConfirm: _pay),
        ],
      ),
    );
  }

  Widget _receipt() {
    final m = _m!;
    final w = WalletScope.read(context);
    return Padding(
      key: const ValueKey('done'),
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
      child: Column(
        children: [
          const Spacer(flex: 2),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutBack,
            builder: (context, v, _) => Transform.scale(
              scale: v,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(color: LumoColors.lime, shape: BoxShape.circle, boxShadow: [BoxShadow(color: LumoColors.lime.withValues(alpha: 0.4), blurRadius: 40)]),
                child: const Icon(Icons.check_rounded, size: 60, color: LumoColors.bg),
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Text('PAYMENT SUCCESSFUL', style: LumoText.caps),
          const SizedBox(height: 12),
          Text(rupiah(_paid), style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w300, letterSpacing: -1.5)),
          const SizedBox(height: 6),
          Text('to ${m.name}', style: LumoText.label.copyWith(fontSize: 14)),
          const SizedBox(height: 26),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: LumoColors.line)),
            child: Column(
              children: [
                _row('Method', 'QRIS · ${w.card.name}'),
                _row('Merchant ID', m.nmid),
                _row('Category', (_cat ?? m.category).name),
                _row('Fee', 'Free'),
                if (_roundUp > 0) _row('Round-up → ${w.pockets.first.name}', '+${rupiah(_roundUp)}'),
              ],
            ),
          ),
          const Spacer(flex: 3),
          PrimaryButton(label: 'Done', color: LumoColors.ink, onTap: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }

  Widget _row(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [Text(a, style: LumoText.label.copyWith(fontSize: 13)), const Spacer(), Text(b, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))]),
      );
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = LumoColors.lime
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 38.0, r = 22.0;
    for (final flip in [const Offset(1, 1), const Offset(-1, 1), const Offset(1, -1), const Offset(-1, -1)]) {
      canvas.save();
      canvas.translate(flip.dx > 0 ? 0 : s.width, flip.dy > 0 ? 0 : s.height);
      canvas.scale(flip.dx, flip.dy);
      canvas.drawPath(
        Path()
          ..moveTo(0, l)
          ..lineTo(0, r)
          ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
          ..lineTo(l, 0),
        p,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The user's own receive QR (decorative pattern).
class _MyQrSheet extends StatelessWidget {
  const _MyQrSheet();

  @override
  Widget build(BuildContext context) {
    return SheetBody(
      title: 'My QR',
      subtitle: 'Anyone with Lumo or any QRIS app can pay you',
      children: [
        Center(
          child: Container(
            width: 220,
            height: 220,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: CustomPaint(painter: _FakeQrPainter()),
          ),
        ),
        const SizedBox(height: 14),
        const Center(child: Text('Raditya Bagas · 8821 0042 1937', style: TextStyle(fontWeight: FontWeight.w600))),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _FakeQrPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    const n = 25;
    final cell = s.width / n;
    final p = Paint()..color = LumoColors.bg;
    final rnd = math.Random(8821);
    bool finder(int x, int y) => (x < 7 && y < 7) || (x >= n - 7 && y < 7) || (x < 7 && y >= n - 7);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (finder(x, y)) continue;
        if (rnd.nextBool()) canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), p);
      }
    }
    for (final o in [Offset.zero, Offset((n - 7) * cell, 0), Offset(0, (n - 7) * cell)]) {
      canvas.drawRect(Rect.fromLTWH(o.dx, o.dy, cell * 7, cell * 7), p);
      canvas.drawRect(Rect.fromLTWH(o.dx + cell, o.dy + cell, cell * 5, cell * 5), Paint()..color = Colors.white);
      canvas.drawRect(Rect.fromLTWH(o.dx + cell * 2, o.dy + cell * 2, cell * 3, cell * 3), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
