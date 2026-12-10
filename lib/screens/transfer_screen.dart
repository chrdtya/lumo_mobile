import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/models.dart';
import '../state/wallet.dart';
import '../ui/theme.dart';
import '../ui/widgets/pressable.dart';
import '../ui/widgets/rolling_number.dart';
import '../ui/widgets/sheet.dart' show CategoryChips;
import 'schedule_screen.dart';

class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key});

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> with TickerProviderStateMixin {
  int _to = 0;
  bool _external = false;
  Bank? _bank;
  String _account = '';
  String? _accName;
  double _savedRoundUp = 0;
  String _amount = '';
  Category _cat = Categories.transfer;
  bool _sending = false;
  bool _done = false;
  String? _error;

  final _stackKey = GlobalKey();
  final _amountKey = GlobalKey();
  final _bankKey = GlobalKey();
  final Map<Contact, GlobalKey> _avatarKeys = {};
  GlobalKey _keyOf(Contact c) => _avatarKeys.putIfAbsent(c, GlobalKey.new);
  final ScrollController _contactsScroll = ScrollController();

  late final AnimationController _fly = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700));
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  Offset _from = Offset.zero;
  Offset _target = Offset.zero;
  final List<_Note> _notes = [];

  double get _value => double.tryParse(_amount) ?? 0.0;

  Contact? get _recipient {
    if (!_external) return WalletScope.read(context).friends[_to];
    if (_bank == null || _accName == null) return null;
    return Contact(_accName!, _account, _bank!.color, bank: _bank!.code);
  }

  void _setMode(bool external) {
    if (_sending || external == _external) return;
    HapticFeedback.selectionClick();
    setState(() {
      _external = external;
      _error = null;
    });
    if (external && _accName == null) _pickBank();
  }

  Future<void> _pickBank() async {
    final res = await showModalBottomSheet<(Bank, String, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: LumoColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _BankSheet(initialBank: _bank, initialAccount: _account),
    );
    if (res == null || !mounted) return;
    setState(() {
      _bank = res.$1;
      _account = res.$2;
      _accName = res.$3;
      _error = null;
    });
  }

  @override
  void dispose() {
    _fly.dispose();
    _pulse.dispose();
    _shake.dispose();
    _contactsScroll.dispose();
    super.dispose();
  }

  void _key(String k) {
    if (_sending) return;
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      if (k == '<') {
        if (_amount.isNotEmpty) _amount = _amount.substring(0, _amount.length - 1);
      } else if (_amount.length < 10) {
        if (_amount.isEmpty && (k == '0' || k == '000')) return;
        _amount = (_amount + k);
        if (_amount.length > 10) _amount = _amount.substring(0, 10);
      }
    });
  }

  void _quick(double v) {
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      _amount = v.round().toString();
    });
  }

  Offset _centerOf(GlobalKey k) {
    final box = k.currentContext?.findRenderObject() as RenderBox?;
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || stack == null) return Offset.zero;
    return stack.globalToLocal(box.localToGlobal(box.size.center(Offset.zero)));
  }

  Future<bool> _send() async {
    final w = WalletScope.read(context);
    final v = _value;
    final to = _recipient;
    String? err;
    if (to == null) {
      err = 'Choose a bank account first';
    } else if (v <= 0) {
      err = 'Enter an amount first';
    } else if (to.isExternal && v < 10000) {
      err = 'Minimum interbank transfer is Rp10.000';
    } else if (w.card.frozen) {
      err = '${w.card.name} is frozen';
    } else if (v + w.feeFor(to) > w.card.balance) {
      err = 'Not enough balance on ${w.card.name}';
    }
    if (err != null) {
      HapticFeedback.heavyImpact();
      setState(() => _error = err);
      _shake.forward(from: 0);
      return false;
    }
    _from = _centerOf(_amountKey);
    _target = _centerOf(_external ? _bankKey : _keyOf(to!));
    final rnd = math.Random();
    _notes
      ..clear()
      ..addAll(List.generate(16, (i) => _Note(delay: i * 0.035, spread: (rnd.nextDouble() - 0.5) * 220, lift: 80 + rnd.nextDouble() * 160, spin: (rnd.nextDouble() - 0.5) * 6, coin: i % 3 == 0)));
    setState(() => _sending = true);
    HapticFeedback.mediumImpact();
    // haptic ticks as notes land
    for (var i = 0; i < 6; i++) {
      Future.delayed(Duration(milliseconds: 700 + i * 110), HapticFeedback.selectionClick);
    }
    await _fly.forward(from: 0);
    _pulse.forward(from: 0);
    _savedRoundUp = w.send(to!, v, '', category: _cat) ?? 0;
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 350));
    if (mounted) setState(() => _done = true);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    final contact = _recipient;
    return Scaffold(
      body: Stack(
        key: _stackKey,
        children: [
          SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              switchInCurve: Curves.easeOutCubic,
              child: _done && contact != null ? _success(contact) : _form(w),
            ),
          ),
          if (_sending && !_done)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _fly,
                  builder: (context, _) => CustomPaint(painter: _FlyPainter(notes: _notes, t: _fly.value, from: _from, to: _target)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _form(Wallet w) {
    return Column(
      key: const ValueKey('form'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
          child: Row(
            children: [
              Pressable(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: LumoColors.surface, shape: BoxShape.circle, border: Border.all(color: LumoColors.line)),
                  child: const Icon(Icons.close_rounded, size: 20),
                ),
              ),
              const Spacer(),
              const Text('Send money', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const Spacer(),
              Pressable(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScheduleScreen())),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: LumoColors.surface, shape: BoxShape.circle, border: Border.all(color: LumoColors.line)),
                  child: const Icon(Icons.event_repeat_rounded, size: 20),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _modeToggle(),
        const SizedBox(height: 16),
        SizedBox(
          height: MediaQuery.sizeOf(context).height < 760 ? 92 : 104,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: _external ? _bankRecipient() : _contactList(),
          ),
        ),
        const Spacer(),
        AnimatedBuilder(
          animation: _shake,
          builder: (context, child) => Transform.translate(offset: Offset(math.sin(_shake.value * math.pi * 6) * 12 * (1 - _shake.value), 0), child: child),
          child: Column(
            children: [
              Text(
                _recipient == null ? 'NO RECIPIENT YET' : 'TO ${_recipient!.name.toUpperCase()}${_external ? ' · ${_bank!.code}' : ''}',
                style: LumoText.caps,
              ),
              const SizedBox(height: 12),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: _sending ? 0.15 : 1,
                child: Row(
                  key: _amountKey,
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8, right: 6),
                      child: Text('Rp', style: TextStyle(fontSize: 22, color: _amount.isEmpty ? LumoColors.mute : LumoColors.ink)),
                    ),
                    _amount.isEmpty
                        ? const Text('0', style: TextStyle(fontSize: 56, fontWeight: FontWeight.w300, color: LumoColors.mute, letterSpacing: -2))
                        : RollingText(rupiah(_value).substring(2), style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w300, letterSpacing: -2), duration: const Duration(milliseconds: 380)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  _error ?? 'From ${w.card.name} · ${rupiah(w.card.balance)} available${_external ? ' · fee ${rupiah(Wallet.interbankFee)}' : ' · free'}',
                  key: ValueKey(_error ?? 'ok'),
                  style: LumoText.label.copyWith(color: _error != null ? LumoColors.coral : LumoColors.mute, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final v in const [50000.0, 100000.0, 250000.0, 500000.0])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Pressable(
                  onTap: () => _quick(v),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: _value == v ? LumoColors.lime.withValues(alpha: 0.14) : LumoColors.surface,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(color: _value == v ? LumoColors.lime : LumoColors.line),
                    ),
                    child: Text('${(v / 1000).round()}K', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _value == v ? LumoColors.lime : LumoColors.ink)),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        CategoryChips(value: _cat, padding: const EdgeInsets.symmetric(horizontal: 22), onChanged: (c) => setState(() => _cat = c)),
        const Spacer(),
        _AmountPad(onKey: _key),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 14),
          child: SlideToConfirm(label: 'Slide to send', enabled: !_sending, onConfirm: _send),
        ),
      ],
    );
  }

  Widget _modeToggle() {
    Widget seg(String label, IconData icon, bool external) {
      final on = _external == external;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _setMode(external),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            height: 42,
            decoration: BoxDecoration(color: on ? LumoColors.lime : Colors.transparent, borderRadius: BorderRadius.circular(21)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: on ? LumoColors.bg : LumoColors.mute),
                const SizedBox(width: 6),
                Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? LumoColors.bg : LumoColors.mute)),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(25), border: Border.all(color: LumoColors.line)),
        child: Row(children: [
          seg('Lumo user · free', Icons.bolt_rounded, false),
          seg('Other bank', Icons.account_balance_rounded, true),
        ]),
      ),
    );
  }

  Widget _contactList() {
    return ListView.separated(
      key: const ValueKey('contacts'),
      controller: _contactsScroll,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      physics: const BouncingScrollPhysics(),
      itemCount: WalletScope.of(context).friends.length,
      separatorBuilder: (_, __) => const SizedBox(width: 16),
      itemBuilder: (context, i) => _avatar(i),
    );
  }

  Widget _bankRecipient() {
    final has = _accName != null && _bank != null;
    return Padding(
      key: const ValueKey('bank'),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Pressable(
        scale: 0.97,
        onTap: _sending ? null : _pickBank,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: LumoColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: has ? LumoColors.lime.withValues(alpha: 0.5) : LumoColors.line),
          ),
          child: Row(
            children: [
              AnimatedBuilder(
                animation: _pulse,
                builder: (context, child) => Transform.scale(scale: 1 + math.sin(_pulse.value * math.pi) * 0.18, child: child),
                child: Container(
                  key: _bankKey,
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: (has ? _bank!.color : LumoColors.mute).withValues(alpha: 0.18), borderRadius: BorderRadius.circular(16)),
                  alignment: Alignment.center,
                  child: has
                      ? Text(_bank!.code.length > 4 ? _bank!.code.substring(0, 3) : _bank!.code,
                          style: TextStyle(color: _bank!.color, fontWeight: FontWeight.w800, fontSize: 13))
                      : const Icon(Icons.add_rounded, color: LumoColors.mute),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(has ? _accName! : 'Choose bank & account', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(has ? '${_bank!.name} · $_account' : 'BCA, BRI, Mandiri, BNI and more', style: LumoText.label),
                  ],
                ),
              ),
              Text(has ? 'Change' : '', style: LumoText.label.copyWith(color: LumoColors.lime)),
              const Icon(Icons.chevron_right_rounded, color: LumoColors.mute),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatar(int i) {
    final c = WalletScope.of(context).friends[i];
    final sel = i == _to;
    return GestureDetector(
      onTap: () {
        if (_sending) return;
        HapticFeedback.selectionClick();
        setState(() => _to = i);
      },
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) {
              final p = sel ? math.sin(_pulse.value * math.pi) : 0.0;
              return Transform.scale(scale: 1 + p * 0.18, child: child);
            },
            child: AnimatedContainer(
              key: _keyOf(c),
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              width: sel ? 66 : 58,
              height: sel ? 66 : 58,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: sel ? LumoColors.lime : Colors.transparent, width: 2)),
              child: Container(
                decoration: BoxDecoration(shape: BoxShape.circle, color: c.color.withValues(alpha: 0.2)),
                alignment: Alignment.center,
                child: Text(c.initials, style: TextStyle(color: c.color, fontWeight: FontWeight.w700, fontSize: 16)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(c.name.split(' ').first, style: LumoText.label.copyWith(color: sel ? LumoColors.ink : LumoColors.mute)),
        ],
      ),
    );
  }

  Widget _success(Contact c) {
    final w = WalletScope.read(context);
    return _SuccessView(
      key: const ValueKey('done'),
      contact: c,
      amount: _value,
      fee: w.feeFor(c),
      roundUp: _savedRoundUp,
      pocketName: w.pockets.isEmpty ? '' : w.pockets.first.name,
      note: _cat.name,
      remaining: w.card.balance,
      onDone: () => Navigator.of(context).pop(),
    );
  }
}

class _Note {
  _Note({required this.delay, required this.spread, required this.lift, required this.spin, required this.coin});
  final double delay;
  final double spread;
  final double lift;
  final double spin;
  final bool coin;
}

class _FlyPainter extends CustomPainter {
  _FlyPainter({required this.notes, required this.t, required this.from, required this.to});
  final List<_Note> notes;
  final double t;
  final Offset from;
  final Offset to;

  @override
  void paint(Canvas canvas, Size size) {
    for (final n in notes) {
      final local = ((t - n.delay) / (1 - 0.6)).clamp(0.0, 1.0);
      if (local <= 0 || local >= 1) continue;
      final e = Curves.easeInOutCubic.transform(local);
      // quadratic bezier with a sideways, upward control point
      final ctrl = Offset((from.dx + to.dx) / 2 + n.spread, math.min(from.dy, to.dy) - n.lift);
      final p = Offset(
        (1 - e) * (1 - e) * from.dx + 2 * (1 - e) * e * ctrl.dx + e * e * to.dx,
        (1 - e) * (1 - e) * from.dy + 2 * (1 - e) * e * ctrl.dy + e * e * to.dy,
      );
      final scale = 1.0 - e * 0.75;
      final alpha = local < 0.1 ? local / 0.1 : (local > 0.85 ? (1 - local) / 0.15 : 1.0);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(n.spin * e);
      canvas.scale(scale);
      if (n.coin) {
        final paint = Paint()
          ..shader = const RadialGradient(colors: [Color(0xFFFFE9A8), LumoColors.gold, Color(0xFFB8862E)]).createShader(Rect.fromCircle(center: Offset.zero, radius: 16));
        canvas.drawCircle(Offset.zero, 16, paint..color = Colors.white.withValues(alpha: alpha));
        final tp = TextPainter(text: const TextSpan(text: 'L', style: TextStyle(color: Color(0xFF6B4A12), fontWeight: FontWeight.w900, fontSize: 16)), textDirection: TextDirection.ltr)..layout();
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      } else {
        final r = RRect.fromRectAndRadius(const Rect.fromLTWH(-30, -16, 60, 32), const Radius.circular(5));
        canvas.drawRRect(r.shift(const Offset(0, 4)), Paint()..color = Colors.black.withValues(alpha: 0.25 * alpha));
        canvas.drawRRect(
          r,
          Paint()
            ..shader = LinearGradient(colors: [const Color(0xFFD7FA6E).withValues(alpha: alpha), const Color(0xFF8BC53A).withValues(alpha: alpha)]).createShader(r.outerRect),
        );
        canvas.drawRRect(r.deflate(4), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xFF3E5C12).withValues(alpha: 0.5 * alpha));
        canvas.drawCircle(Offset.zero, 8, Paint()..color = const Color(0xFF3E5C12).withValues(alpha: 0.35 * alpha));
      }
      canvas.restore();
    }
    // landing glow at the avatar
    final glow = ((t - 0.55) / 0.45).clamp(0.0, 1.0);
    if (glow > 0) {
      canvas.drawCircle(
        to,
        30 + glow * 40,
        Paint()
          ..color = LumoColors.lime.withValues(alpha: (1 - glow) * 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FlyPainter old) => old.t != t;
}

class _AmountPad extends StatelessWidget {
  const _AmountPad({required this.onKey});
  final ValueChanged<String> onKey;

  @override
  Widget build(BuildContext context) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '000', '0', '<'];
    final compact = MediaQuery.sizeOf(context).height < 760;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: compact ? 3.1 : 2.3,
        children: [
          for (final k in keys)
            Pressable(
              haptic: false,
              scale: 0.85,
              onTap: () => onKey(k),
              child: Center(
                child: k == '<'
                    ? const Icon(Icons.backspace_outlined, size: 22)
                    : Text(k, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w400)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Drag the knob to the end to confirm. Returns to start if the action fails.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({super.key, required this.label, required this.onConfirm, this.enabled = true});
  final String label;
  final Future<bool> Function() onConfirm;
  final bool enabled;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm> with SingleTickerProviderStateMixin {
  double _x = 0;
  bool _locked = false;
  late final AnimationController _back = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  double _backFrom = 0;
  int _lastTick = 0;

  @override
  void initState() {
    super.initState();
    _back.addListener(() => setState(() => _x = _backFrom * (1 - Curves.easeOutBack.transform(_back.value))));
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, cons) {
        const h = 66.0;
        const knob = 56.0;
        final max = cons.maxWidth - knob - 10;
        final p = max <= 0 ? 0.0 : (_x / max).clamp(0.0, 1.0);
        return Container(
          height: h,
          decoration: BoxDecoration(
            color: LumoColors.surface,
            borderRadius: BorderRadius.circular(h / 2),
            border: Border.all(color: Color.lerp(LumoColors.line, LumoColors.lime, p)!),
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              // fill
              Container(
                width: _x + knob + 10,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(h / 2),
                  gradient: LinearGradient(colors: [LumoColors.lime.withValues(alpha: 0.0), LumoColors.lime.withValues(alpha: 0.25 * p + 0.05)]),
                ),
              ),
              Center(
                child: Opacity(
                  opacity: (1 - p * 1.6).clamp(0.0, 1.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: LumoColors.ink)),
                      const SizedBox(width: 8),
                      const Icon(Icons.keyboard_double_arrow_right_rounded, color: LumoColors.mute, size: 20),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 5 + _x,
                child: GestureDetector(
                  onHorizontalDragStart: (_) => _back.stop(),
                  onHorizontalDragUpdate: !widget.enabled || _locked
                      ? null
                      : (d) {
                          setState(() => _x = (_x + d.delta.dx).clamp(0.0, max));
                          final tick = (p * 10).floor();
                          if (tick != _lastTick) {
                            _lastTick = tick;
                            HapticFeedback.selectionClick();
                          }
                        },
                  onHorizontalDragEnd: !widget.enabled || _locked
                      ? null
                      : (_) async {
                          if (p > 0.88) {
                            setState(() {
                              _x = max;
                              _locked = true;
                            });
                            final ok = await widget.onConfirm();
                            if (!ok && mounted) {
                              setState(() => _locked = false);
                              _backFrom = _x;
                              _back.forward(from: 0);
                            }
                          } else {
                            _backFrom = _x;
                            _back.forward(from: 0);
                          }
                        },
                  child: Container(
                    width: knob,
                    height: knob,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: LumoColors.lime,
                      boxShadow: [BoxShadow(color: LumoColors.lime.withValues(alpha: 0.4), blurRadius: 18)],
                    ),
                    child: _locked
                        ? const Padding(padding: EdgeInsets.all(17), child: CircularProgressIndicator(strokeWidth: 2.4, color: LumoColors.bg))
                        : const Icon(Icons.arrow_forward_rounded, color: LumoColors.bg),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SuccessView extends StatefulWidget {
  const _SuccessView({
    super.key,
    required this.contact,
    required this.amount,
    required this.fee,
    required this.roundUp,
    required this.pocketName,
    required this.note,
    required this.remaining,
    required this.onDone,
  });
  final Contact contact;
  final double amount;
  final double fee;
  final double roundUp;
  final String pocketName;
  final String note;
  final double remaining;
  final VoidCallback onDone;

  @override
  State<_SuccessView> createState() => _SuccessViewState();
}

class _SuccessViewState extends State<_SuccessView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();
  final String _ref = 'LM${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final ring = Curves.easeOutCubic.transform((_c.value / 0.5).clamp(0.0, 1.0));
        final check = Curves.easeOutCubic.transform(((_c.value - 0.25) / 0.35).clamp(0.0, 1.0));
        final text = Curves.easeOutCubic.transform(((_c.value - 0.45) / 0.4).clamp(0.0, 1.0));
        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
          child: Column(
            children: [
              const Spacer(flex: 2),
              SizedBox(
                width: 180,
                height: 180,
                child: CustomPaint(painter: _CheckPainter(ring: ring, check: check)),
              ),
              const SizedBox(height: 30),
              Opacity(
                opacity: text,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - text)),
                  child: Column(
                    children: [
                      const Text('Money sent', style: LumoText.caps),
                      const SizedBox(height: 12),
                      Text(rupiah(widget.amount), style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w300, letterSpacing: -1.5)),
                      const SizedBox(height: 8),
                      Text(
                        widget.contact.isExternal
                            ? 'to ${widget.contact.name} · ${widget.contact.bank} ${widget.contact.handle}'
                            : 'to ${widget.contact.name} · ${widget.contact.handle}',
                        textAlign: TextAlign.center,
                        style: LumoText.label.copyWith(fontSize: 14)),
                      const SizedBox(height: 28),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: LumoColors.line)),
                        child: Column(
                          children: [
                            _row('Reference', _ref),
                            _row('Category', widget.note),
                            _row('Method', widget.contact.isExternal ? 'BI-FAST' : 'Lumo instant'),
                            _row('Fee', widget.fee > 0 ? rupiah(widget.fee) : 'Free'),
                            if (widget.roundUp > 0) _row('Round-up → ${widget.pocketName}', '+${rupiah(widget.roundUp)}'),
                            _row('Remaining balance', rupiah(widget.remaining)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(flex: 3),
              Opacity(
                opacity: text,
                child: Pressable(
                  onTap: widget.onDone,
                  child: Container(
                    height: 60,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: LumoColors.ink, borderRadius: BorderRadius.circular(30)),
                    child: const Text('Done', style: TextStyle(color: LumoColors.bg, fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _row(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [Text(a, style: LumoText.label.copyWith(fontSize: 13)), const Spacer(), Text(b, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))]),
      );
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.ring, required this.check});
  final double ring;
  final double check;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 0.32;
    // burst rays
    final rays = Paint()
      ..color = LumoColors.lime.withValues(alpha: (1 - ring) * 0.9)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final a = i / 12 * math.pi * 2;
      final d1 = r + 10 + ring * 30;
      final d2 = r + 18 + ring * 48;
      canvas.drawLine(c + Offset(math.cos(a), math.sin(a)) * d1, c + Offset(math.cos(a), math.sin(a)) * d2, rays);
    }
    canvas.drawCircle(c, r * (0.6 + 0.4 * ring), Paint()..color = LumoColors.lime.withValues(alpha: 0.12 + 0.88 * ring));
    canvas.drawCircle(
      c,
      r * 1.25,
      Paint()
        ..color = LumoColors.lime.withValues(alpha: 0.15 * ring)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
    );
    if (check > 0) {
      final path = Path()
        ..moveTo(c.dx - r * 0.42, c.dy + r * 0.02)
        ..lineTo(c.dx - r * 0.1, c.dy + r * 0.34)
        ..lineTo(c.dx + r * 0.46, c.dy - r * 0.3);
      final metric = path.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, metric.length * check),
        Paint()
          ..color = LumoColors.bg
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CheckPainter old) => old.ring != ring || old.check != check;
}

/// Pick a destination bank, type the account number, and verify the holder name.
class _BankSheet extends StatefulWidget {
  const _BankSheet({this.initialBank, this.initialAccount = ''});
  final Bank? initialBank;
  final String initialAccount;

  @override
  State<_BankSheet> createState() => _BankSheetState();
}

class _BankSheetState extends State<_BankSheet> {
  Bank? _bank;
  late final TextEditingController _acc = TextEditingController(text: widget.initialAccount);
  bool _checking = false;
  String? _name;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bank = widget.initialBank;
  }

  @override
  void dispose() {
    _acc.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    FocusScope.of(context).unfocus();
    if (_bank == null) return setState(() => _error = 'Pick a bank first');
    if (_acc.text.length < 8) return setState(() => _error = 'Account number must be at least 8 digits');
    setState(() {
      _checking = true;
      _error = null;
      _name = null;
    });
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _checking = false;
      _name = Seed.lookupName(_acc.text);
    });
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(22, 12, 22, 22 + inset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: LumoColors.line, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 18),
          const Text('Transfer to other bank', style: LumoText.title),
          const SizedBox(height: 4),
          Text('Arrives in seconds via BI-FAST · fee ${rupiah(Wallet.interbankFee)}', style: LumoText.label),
          const SizedBox(height: 18),
          const Text('BANK', style: LumoText.caps),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final b in Seed.banks)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _bank = b;
                      _name = null;
                      _error = null;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: _bank == b ? b.color.withValues(alpha: 0.2) : LumoColors.bg,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(color: _bank == b ? b.color : LumoColors.line),
                    ),
                    child: Text(b.code, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _bank == b ? LumoColors.ink : LumoColors.mute)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          const Text('ACCOUNT NUMBER', style: LumoText.caps),
          const SizedBox(height: 10),
          TextField(
            controller: _acc,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(16)],
            onChanged: (_) => setState(() {
              _name = null;
              _error = null;
            }),
            style: const TextStyle(fontSize: 18, letterSpacing: 1.5),
            decoration: InputDecoration(
              hintText: 'e.g. 0123456789',
              hintStyle: const TextStyle(color: LumoColors.mute),
              filled: true,
              fillColor: LumoColors.bg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _name != null
                ? Container(
                    key: const ValueKey('ok'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: LumoColors.lime.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: LumoColors.lime.withValues(alpha: 0.4))),
                    child: Row(children: [
                      const Icon(Icons.verified_rounded, color: LumoColors.lime, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_name!, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${_bank!.name} · ${_acc.text}', style: LumoText.label),
                        ]),
                      ),
                    ]),
                  )
                : Text(_error ?? 'We verify the account holder before you send.',
                    key: ValueKey(_error), style: LumoText.label.copyWith(color: _error != null ? LumoColors.coral : LumoColors.mute)),
          ),
          const SizedBox(height: 18),
          Pressable(
            onTap: _checking ? null : (_name != null ? () => Navigator.of(context).pop((_bank!, _acc.text, _name!)) : _check),
            child: Container(
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _name != null ? LumoColors.lime : LumoColors.ink, borderRadius: BorderRadius.circular(28)),
              child: _checking
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: LumoColors.bg))
                  : Text(_name != null ? 'Use this account' : 'Check account',
                      style: const TextStyle(color: LumoColors.bg, fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
