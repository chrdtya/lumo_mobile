import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/models.dart';
import '../state/wallet.dart';
import '../ui/theme.dart';
import '../ui/widgets/rolling_number.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> with TickerProviderStateMixin {
  bool _month = true;
  int? _scrub;
  int? _selCat;
  late final AnimationController _draw = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..forward();
  late final AnimationController _donut = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();

  @override
  void dispose() {
    _draw.dispose();
    _donut.dispose();
    super.dispose();
  }

  void _setPeriod(bool month) {
    if (month == _month) return;
    HapticFeedback.selectionClick();
    setState(() {
      _month = month;
      _scrub = null;
    });
    _draw.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    final data = _month ? w.daily : w.daily.sublist(w.daily.length - 7);
    final total = data.fold(0.0, (s, v) => s + v);
    final shown = _scrub == null ? total : data[_scrub!];
    final dayLabel = _scrub == null ? (_month ? 'Last 30 days' : 'Last 7 days') : _dayName(data.length - 1 - _scrub!);
    final cats = w.byCategory;
    final catTotal = cats.values.fold(0.0, (s, v) => s + v);
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(22, MediaQuery.paddingOf(context).top + 14, 22, 140),
      children: [
        const Text('Insights', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600, letterSpacing: -1)),
        const SizedBox(height: 20),
        _segmented(),
        const SizedBox(height: 26),
        Text(dayLabel.toUpperCase(), style: LumoText.caps),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(padding: EdgeInsets.only(top: 6, right: 4), child: Text('Rp', style: TextStyle(fontSize: 18, color: LumoColors.mute))),
            RollingText(rupiah(shown).substring(2), style: LumoText.display.copyWith(fontSize: 40), duration: const Duration(milliseconds: 350)),
          ],
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, cons) {
            final width = cons.maxWidth;
            void hit(double dx) {
              final i = ((dx / width) * (data.length - 1)).round().clamp(0, data.length - 1);
              if (i != _scrub) {
                HapticFeedback.selectionClick();
                setState(() => _scrub = i);
              }
            }

            return GestureDetector(
              onHorizontalDragStart: (d) => hit(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => hit(d.localPosition.dx),
              onHorizontalDragEnd: (_) => setState(() => _scrub = null),
              onTapDown: (d) => hit(d.localPosition.dx),
              onTapUp: (_) => Future.delayed(const Duration(milliseconds: 900), () {
                if (mounted) setState(() => _scrub = null);
              }),
              child: AnimatedBuilder(
                animation: _draw,
                builder: (context, _) => CustomPaint(
                  size: Size(width, 200),
                  painter: _LineChart(data: data, progress: Curves.easeOutCubic.transform(_draw.value), scrub: _scrub),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Text('Drag across the chart to explore', style: LumoText.label.copyWith(fontSize: 11), textAlign: TextAlign.center),
        const SizedBox(height: 34),
        const Text('By category', style: LumoText.title),
        const SizedBox(height: 18),
        Center(
          child: GestureDetector(
            onTapUp: (d) {
              const size = 220.0;
              final v = d.localPosition - const Offset(size / 2, size / 2);
              if (v.distance < 60 || v.distance > 112) {
                setState(() => _selCat = null);
                return;
              }
              var a = math.atan2(v.dy, v.dx) + math.pi / 2;
              if (a < 0) a += math.pi * 2;
              final frac = a / (math.pi * 2);
              var acc = 0.0;
              final values = cats.values.toList();
              for (var i = 0; i < values.length; i++) {
                acc += values[i] / catTotal;
                if (frac <= acc) {
                  HapticFeedback.selectionClick();
                  setState(() => _selCat = _selCat == i ? null : i);
                  break;
                }
              }
            },
            child: AnimatedBuilder(
              animation: _donut,
              builder: (context, _) => SizedBox(
                width: 220,
                height: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(220, 220),
                      painter: _Donut(values: cats.values.toList(), colors: cats.keys.map((c) => c.color).toList(), progress: Curves.easeInOutCubic.transform(_donut.value), selected: _selCat),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_selCat == null ? 'Spent' : cats.keys.elementAt(_selCat!).name, style: LumoText.label),
                        const SizedBox(height: 4),
                        Text(
                          _selCat == null ? rupiah(catTotal) : '${(cats.values.elementAt(_selCat!) / catTotal * 100).round()}%',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.6),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        for (var i = 0; i < cats.length; i++) _catRow(i, cats.keys.elementAt(i), cats.values.elementAt(i), catTotal),
      ],
    );
  }

  Widget _segmented() {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(23), border: Border.all(color: LumoColors.line)),
      child: LayoutBuilder(
        builder: (context, cons) {
          final half = cons.maxWidth / 2;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                left: _month ? half : 0,
                width: half,
                top: 0,
                bottom: 0,
                child: Container(decoration: BoxDecoration(color: LumoColors.lime, borderRadius: BorderRadius.circular(19))),
              ),
              Row(
                children: [
                  _segBtn('Week', !_month, () => _setPeriod(false)),
                  _segBtn('Month', _month, () => _setPeriod(true)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _segBtn(String t, bool on, VoidCallback tap) => Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: tap,
          child: Center(
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: on ? LumoColors.bg : LumoColors.mute),
              child: Text(t),
            ),
          ),
        ),
      );

  Widget _catRow(int i, Category c, double v, double total) {
    final sel = _selCat == i;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selCat = sel ? null : i);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: sel ? c.color.withValues(alpha: 0.1) : LumoColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: sel ? c.color.withValues(alpha: 0.6) : LumoColors.line),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: c.color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(13)),
              child: Icon(c.icon, color: c.color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(c.name, style: LumoText.body.copyWith(fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Text(rupiah(v), style: LumoText.body.copyWith(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: total == 0 ? 0 : v / total),
                      duration: Duration(milliseconds: 900 + i * 120),
                      curve: Curves.easeOutCubic,
                      builder: (context, f, _) => LinearProgressIndicator(value: f, minHeight: 5, backgroundColor: LumoColors.surfaceHi, valueColor: AlwaysStoppedAnimation(c.color)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _dayName(int daysAgo) {
    if (daysAgo == 0) return 'Today';
    if (daysAgo == 1) return 'Yesterday';
    final d = DateTime.now().subtract(Duration(days: daysAgo));
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day} ${m[d.month - 1]}';
  }
}

class _LineChart extends CustomPainter {
  _LineChart({required this.data, required this.progress, required this.scrub});
  final List<double> data;
  final double progress;
  final int? scrub;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final maxV = data.reduce(math.max) * 1.15;
    Offset pt(int i) => Offset(i / (data.length - 1) * size.width, size.height - (data[i] / maxV) * size.height * progress);

    // grid
    final grid = Paint()
      ..color = LumoColors.line
      ..strokeWidth = 1;
    for (var g = 1; g <= 3; g++) {
      final y = size.height * g / 4;
      for (var x = 0.0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(x + 3, y), grid);
      }
    }

    // smooth path (Catmull-Rom → cubic)
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 0; i < data.length - 1; i++) {
      final p0 = pt(math.max(0, i - 1));
      final p1 = pt(i);
      final p2 = pt(i + 1);
      final p3 = pt(math.min(data.length - 1, i + 2));
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [LumoColors.lime.withValues(alpha: 0.28), LumoColors.lime.withValues(alpha: 0)])
            .createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = LumoColors.lime
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    if (scrub != null) {
      final p = pt(scrub!);
      canvas.drawLine(Offset(p.dx, 0), Offset(p.dx, size.height), Paint()
        ..color = LumoColors.ink.withValues(alpha: 0.35)
        ..strokeWidth = 1);
      canvas.drawCircle(p, 14, Paint()..color = LumoColors.lime.withValues(alpha: 0.2));
      canvas.drawCircle(p, 6, Paint()..color = LumoColors.lime);
      canvas.drawCircle(p, 6, Paint()
        ..color = LumoColors.bg
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    } else {
      final p = pt(data.length - 1);
      canvas.drawCircle(p, 5, Paint()..color = LumoColors.lime);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChart old) => old.progress != progress || old.scrub != scrub || old.data != data;
}

class _Donut extends CustomPainter {
  _Donut({required this.values, required this.colors, required this.progress, required this.selected});
  final List<double> values;
  final List<Color> colors;
  final double progress;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (s, v) => s + v);
    if (total == 0) return;
    final c = size.center(Offset.zero);
    var start = -math.pi / 2;
    const gap = 0.04;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2 * progress;
      final sel = selected == i;
      final dim = selected != null && !sel;
      final mid = start + sweep / 2;
      final push = sel ? 8.0 : 0.0;
      final center = c + Offset(math.cos(mid), math.sin(mid)) * push;
      final r = sel ? 92.0 : 86.0;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        start + gap / 2,
        math.max(0.0, sweep - gap),
        false,
        Paint()
          ..color = colors[i].withValues(alpha: dim ? 0.3 : 1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = sel ? 30 : 24
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _Donut old) => old.progress != progress || old.selected != selected;
}
