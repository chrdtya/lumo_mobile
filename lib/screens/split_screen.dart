import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/models.dart';
import '../state/wallet.dart';
import '../ui/theme.dart';
import '../ui/widgets/pressable.dart';
import '../ui/widgets/sheet.dart';
import 'add_friend_sheet.dart';

/// Split a bill with friends and track who has paid back.
class SplitScreen extends StatelessWidget {
  const SplitScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    final waiting = w.splits.fold(0.0, (a, b) => a + b.owed - b.collected);
    final people = w.splits.expand((b) => b.shares).where((s) => !s.paid).length;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 40),
          children: [
            ScreenHeader(title: 'Split bill', onAdd: () => showLumoSheet(context, const _NewSplitSheet())),
            const SizedBox(height: 28),
            const Text('WAITING TO BE PAID BACK', style: LumoText.caps),
            const SizedBox(height: 8),
            Text(w.hidden ? 'Rp ••••••' : rupiah(waiting), style: LumoText.display),
            const SizedBox(height: 6),
            Text(people == 0 ? 'Everyone has paid. Nice!' : 'from $people ${people == 1 ? 'friend' : 'friends'}', style: LumoText.label.copyWith(fontSize: 13)),
            const SizedBox(height: 24),
            if (w.splits.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(child: Text('No bills yet. Tap + to split one.', style: LumoText.label.copyWith(fontSize: 14))),
              ),
            for (final b in w.splits) Padding(padding: const EdgeInsets.only(bottom: 12), child: _BillCard(bill: b)),
          ],
        ),
      ),
    );
  }
}

class _BillCard extends StatelessWidget {
  const _BillCard({required this.bill});
  final SplitBill bill;

  @override
  Widget build(BuildContext context) {
    final b = bill;
    return Pressable(
      scale: 0.97,
      onTap: () => showLumoSheet(context, _BillSheet(bill: b)),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: LumoColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: b.settled ? LumoColors.lime.withValues(alpha: 0.4) : LumoColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(b.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                _StatusPill(settled: b.settled, text: b.settled ? 'Settled' : '${b.paidCount}/${b.shares.length} paid'),
              ],
            ),
            const SizedBox(height: 4),
            Text('${shortDate(b.date)} · total ${rupiah(b.total)} · ${rupiah(b.shares.first.amount)} each', style: LumoText.label),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: b.owed == 0 ? 0 : b.collected / b.owed),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => LinearProgressIndicator(value: v, minHeight: 6, backgroundColor: LumoColors.surfaceHi, color: LumoColors.lime),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final s in b.shares)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Avatar(initials: s.contact.initials, color: s.contact.color, size: 36, badge: _badge(s.paid)),
                  ),
                const Spacer(),
                Text('${rupiah(b.collected)} received', style: LumoText.label),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Widget _badge(bool paid) => Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(color: paid ? LumoColors.lime : LumoColors.gold, shape: BoxShape.circle, border: Border.all(color: LumoColors.surface, width: 2)),
      child: Icon(paid ? Icons.check_rounded : Icons.schedule_rounded, size: 9, color: LumoColors.bg),
    );

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.settled, required this.text});
  final bool settled;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = settled ? LumoColors.lime : LumoColors.gold;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(100)),
      child: Text(text, style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

/// Detail: who paid, who didn't; remind or mark cash payments.
class _BillSheet extends StatefulWidget {
  const _BillSheet({required this.bill});
  final SplitBill bill;

  @override
  State<_BillSheet> createState() => _BillSheetState();
}

class _BillSheetState extends State<_BillSheet> {
  bool _reminding = false;

  Future<void> _remind() async {
    final w = WalletScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final unpaid = widget.bill.shares.where((s) => !s.paid).toList();
    if (unpaid.isEmpty) return;
    HapticFeedback.mediumImpact();
    setState(() => _reminding = true);
    lumoToast(context, 'Reminder sent to ${unpaid.map((s) => s.contact.name.split(' ').first).join(', ')}');
    // Demo: one friend pays shortly after being reminded.
    await Future.delayed(const Duration(milliseconds: 2600));
    final s = unpaid[math.Random().nextInt(unpaid.length)];
    if (s.paid) return;
    w.markPaid(widget.bill, s);
    HapticFeedback.heavyImpact();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('💸 ${s.contact.name} paid you ${rupiah(s.amount)}'),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(22, 0, 22, 24),
        backgroundColor: LumoColors.surfaceHi,
      ));
    if (mounted) setState(() => _reminding = false);
  }

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    final b = widget.bill;
    return SheetBody(
      title: b.title,
      subtitle: 'Total ${rupiah(b.total)} · ${rupiah(b.collected)} of ${rupiah(b.owed)} back',
      children: [
        for (final s in b.shares)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Avatar(initials: s.contact.initials, color: s.contact.color, size: 44, badge: _badge(s.paid)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(child: Text(s.contact.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
                        if (s.contact.guest) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: LumoColors.gold.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                            child: const Text('Guest', style: TextStyle(color: LumoColors.gold, fontSize: 10, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ]),
                      const SizedBox(height: 2),
                      Text(s.paid ? 'Paid ${rupiah(s.amount)}' : 'Owes ${rupiah(s.amount)}',
                          style: LumoText.label.copyWith(color: s.paid ? LumoColors.lime : LumoColors.gold)),
                    ],
                  ),
                ),
                if (!s.paid)
                  Pressable(
                    onTap: () {
                      w.markPaid(b, s);
                      HapticFeedback.mediumImpact();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(100), border: Border.all(color: LumoColors.line)),
                      child: const Text('Paid in cash', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        if (!b.settled)
          PrimaryButton(label: _reminding ? 'Waiting for payment…' : 'Remind everyone', onTap: _reminding ? null : _remind)
        else
          PrimaryButton(
            label: 'Archive bill',
            color: LumoColors.ink,
            onTap: () {
              w.deleteSplit(b);
              Navigator.of(context).pop();
            },
          ),
      ],
    );
  }
}

class _NewSplitSheet extends StatefulWidget {
  const _NewSplitSheet();

  @override
  State<_NewSplitSheet> createState() => _NewSplitSheetState();
}

class _NewSplitSheetState extends State<_NewSplitSheet> {
  final _title = TextEditingController();
  final _total = TextEditingController();
  final Set<Contact> _picked = {};
  bool _includeMe = true;

  double get _amount => double.tryParse(_total.text) ?? 0;
  int get _people => _picked.length + (_includeMe ? 1 : 0);
  double get _each => _people == 0 ? 0 : (_amount / _people / 100).ceil() * 100.0;
  bool get _valid => _title.text.trim().isNotEmpty && _amount >= 1000 && _picked.isNotEmpty;

  @override
  void dispose() {
    _title.dispose();
    _total.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SheetBody(
      title: 'New split bill',
      subtitle: 'Your friends get a payment request in Lumo',
      children: [
        LumoField(controller: _title, hint: 'What for? e.g. 🍕 Pizza Friday', onChanged: (_) => setState(() {})),
        const SizedBox(height: 12),
        LumoField(controller: _total, hint: 'Total bill', number: true, big: true, onChanged: (_) => setState(() {})),
        const SizedBox(height: 18),
        const Text('SPLIT WITH', style: LumoText.caps),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in WalletScope.of(context).contacts)
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _picked.contains(c) ? _picked.remove(c) : _picked.add(c));
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.fromLTRB(5, 5, 12, 5),
                  decoration: BoxDecoration(
                    color: _picked.contains(c) ? c.color.withValues(alpha: 0.16) : LumoColors.bg,
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: _picked.contains(c) ? c.color : LumoColors.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Avatar(initials: c.initials, color: c.color, size: 26),
                      const SizedBox(width: 8),
                      Text(c.name.split(' ').first, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      if (c.guest) ...[
                        const SizedBox(width: 6),
                        Text('guest', style: TextStyle(fontSize: 10, color: LumoColors.gold.withValues(alpha: 0.9))),
                      ],
                    ],
                  ),
                ),
              ),
            GestureDetector(
              onTap: () async {
                final added = await showLumoSheet<Contact>(context, const AddFriendSheet());
                if (added != null && mounted) setState(() => _picked.add(added));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: LumoColors.lime.withValues(alpha: 0.6)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person_add_alt_1_rounded, size: 16, color: LumoColors.lime),
                    SizedBox(width: 6),
                    Text('Add', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: LumoColors.lime)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(child: Text('Include my share', style: TextStyle(fontWeight: FontWeight.w500))),
            Switch(
              value: _includeMe,
              activeThumbColor: LumoColors.bg,
              activeTrackColor: LumoColors.lime,
              onChanged: (v) => setState(() => _includeMe = v),
            ),
          ],
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: LumoColors.bg, borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              Text('$_people people', style: LumoText.label.copyWith(fontSize: 13)),
              const Spacer(),
              Text('${rupiah(_each)} each', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: LumoColors.lime)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: _picked.isEmpty ? 'Pick at least one friend' : 'Send ${_picked.length} requests',
          onTap: !_valid
              ? null
              : () {
                  WalletScope.read(context).createSplit(_title.text.trim(), _amount, _picked.toList(), includeMe: _includeMe);
                  HapticFeedback.heavyImpact();
                  Navigator.of(context).pop();
                  lumoToast(context, 'Requests sent to ${_picked.length} friends');
                },
        ),
      ],
    );
  }
}
