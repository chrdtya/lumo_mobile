import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/models.dart';
import '../state/wallet.dart';
import '../ui/theme.dart';
import '../ui/widgets/pressable.dart';
import '../ui/widgets/sheet.dart';

/// Recurring monthly transfers (rent, subscriptions, allowance…).
class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    final active = w.schedules.where((s) => s.active);
    final monthly = active.fold(0.0, (a, s) => a + s.amount);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 40),
          children: [
            ScreenHeader(title: 'Scheduled', onAdd: () => showLumoSheet(context, const _NewScheduleSheet())),
            const SizedBox(height: 28),
            const Text('GOING OUT EVERY MONTH', style: LumoText.caps),
            const SizedBox(height: 8),
            Text(w.hidden ? 'Rp ••••••' : rupiah(monthly), style: LumoText.display),
            const SizedBox(height: 6),
            Text('${active.length} active · paid automatically from ${w.card.name}', style: LumoText.label.copyWith(fontSize: 13)),
            const SizedBox(height: 24),
            if (w.schedules.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(child: Text('Nothing scheduled. Tap + to add rent, bills…', style: LumoText.label.copyWith(fontSize: 14))),
              ),
            for (final s in w.schedules) Padding(padding: const EdgeInsets.only(bottom: 12), child: _ScheduleCard(s: s)),
          ],
        ),
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({required this.s});
  final Schedule s;

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    final soon = s.nextRun.difference(DateTime.now()).inDays <= 3;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: s.active ? 1 : 0.55,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: LumoColors.line)),
        child: Column(
          children: [
            Row(
              children: [
                Avatar(initials: s.to.initials, color: s.to.color, size: 44),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.note, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text('to ${s.to.name} · every ${_ordinal(s.day)}', style: LumoText.label),
                    ],
                  ),
                ),
                Switch(
                  value: s.active,
                  activeThumbColor: LumoColors.bg,
                  activeTrackColor: LumoColors.lime,
                  onChanged: (_) {
                    HapticFeedback.selectionClick();
                    w.toggleSchedule(s);
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(w.hidden ? 'Rp ••••' : rupiah(s.amount), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                const Spacer(),
                Icon(Icons.event_rounded, size: 15, color: soon && s.active ? LumoColors.gold : LumoColors.mute),
                const SizedBox(width: 4),
                Text(s.active ? 'Next: ${shortDate(s.nextRun)}' : 'Paused',
                    style: LumoText.label.copyWith(color: soon && s.active ? LumoColors.gold : LumoColors.mute)),
              ],
            ),
            if (s.lastRun != null) ...[
              const SizedBox(height: 6),
              Align(alignment: Alignment.centerLeft, child: Text('Last paid ${shortDate(s.lastRun!)}', style: LumoText.label.copyWith(color: LumoColors.lime))),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _small('Pay now', LumoColors.lime, () {
                    final ok = w.runSchedule(s);
                    HapticFeedback.heavyImpact();
                    lumoToast(context, ok ? 'Sent ${rupiah(s.amount)} to ${s.to.name}' : 'Not enough balance on ${w.card.name}');
                  }),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _small('Delete', LumoColors.coral, () async {
                    final yes = await showLumoSheet<bool>(
                      context,
                      SheetBody(title: 'Delete this schedule?', subtitle: '${s.note} · ${rupiah(s.amount)} every ${_ordinal(s.day)}', children: [
                        Builder(builder: (c) => PrimaryButton(label: 'Delete', color: LumoColors.coral, onTap: () => Navigator.of(c).pop(true))),
                      ]),
                    );
                    if (yes == true) w.deleteSchedule(s);
                  }),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _small(String label, Color c, VoidCallback onTap) => Pressable(
        onTap: onTap,
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
          child: Text(label, style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 13)),
        ),
      );
}

String _ordinal(int d) {
  if (d >= 11 && d <= 13) return '${d}th';
  return '$d${switch (d % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' }}';
}

class _NewScheduleSheet extends StatefulWidget {
  const _NewScheduleSheet();

  @override
  State<_NewScheduleSheet> createState() => _NewScheduleSheetState();
}

class _NewScheduleSheetState extends State<_NewScheduleSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  int? _to;
  int _day = 1;

  double get _value => double.tryParse(_amount.text) ?? 0;
  bool get _valid => _to != null && _value >= 1000;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SheetBody(
      title: 'New scheduled transfer',
      subtitle: 'Sent automatically every month',
      children: [
        const Text('TO', style: LumoText.caps),
        const SizedBox(height: 10),
        SizedBox(
          height: 74,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: WalletScope.of(context).friends.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, i) {
              final c = WalletScope.of(context).friends[i];
              final on = _to == i;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _to = i);
                },
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: on ? LumoColors.lime : Colors.transparent, width: 2)),
                      child: Avatar(initials: c.initials, color: c.color, size: 44),
                    ),
                    const SizedBox(height: 4),
                    Text(c.name.split(' ').first, style: LumoText.label.copyWith(color: on ? LumoColors.ink : LumoColors.mute)),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        LumoField(controller: _amount, hint: 'Amount', number: true, big: true, onChanged: (_) => setState(() {})),
        const SizedBox(height: 12),
        LumoField(controller: _note, hint: 'Label, e.g. 🏠 Kos bulanan'),
        const SizedBox(height: 18),
        Text('EVERY MONTH ON THE ${_ordinal(_day).toUpperCase()}', style: LumoText.caps),
        const SizedBox(height: 10),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 28,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final d = i + 1;
              final on = d == _day;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _day = d);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: on ? LumoColors.lime : LumoColors.bg, borderRadius: BorderRadius.circular(14)),
                  child: Text('$d', style: TextStyle(fontWeight: FontWeight.w600, color: on ? LumoColors.bg : LumoColors.ink)),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          label: 'Schedule transfer',
          onTap: !_valid
              ? null
              : () {
                  final note = _note.text.trim().isEmpty ? 'Monthly transfer' : _note.text.trim();
                  WalletScope.read(context).addSchedule(WalletScope.read(context).friends[_to!], _value, _day, note);
                  HapticFeedback.heavyImpact();
                  Navigator.of(context).pop();
                },
        ),
      ],
    );
  }
}
