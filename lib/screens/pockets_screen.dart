import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/models.dart';
import '../state/wallet.dart';
import '../ui/theme.dart';
import '../ui/widgets/pressable.dart';

/// Savings pockets with goals, plus the automatic round-up switch.
class PocketsScreen extends StatelessWidget {
  const PocketsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 40),
          children: [
            Row(
              children: [
                Pressable(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: LumoColors.surface, shape: BoxShape.circle, border: Border.all(color: LumoColors.line)),
                    child: const Icon(Icons.arrow_back_rounded, size: 20),
                  ),
                ),
                const Spacer(),
                const Text('Pockets', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const Spacer(),
                Pressable(
                  onTap: () => _newPocket(context),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(color: LumoColors.lime, shape: BoxShape.circle),
                    child: const Icon(Icons.add_rounded, color: LumoColors.bg),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            const Text('SAVED IN POCKETS', style: LumoText.caps),
            const SizedBox(height: 8),
            Text(w.hidden ? 'Rp ••••••' : rupiah(w.pocketTotal), style: LumoText.display),
            const SizedBox(height: 22),
            RoundUpTile(wallet: w),
            const SizedBox(height: 22),
            for (final p in w.pockets) Padding(padding: const EdgeInsets.only(bottom: 12), child: PocketTile(pocket: p, hidden: w.hidden, onTap: () => _move(context, p))),
          ],
        ),
      ),
    );
  }

  static Future<void> _move(BuildContext context, Pocket p) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: LumoColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _MoveSheet(pocket: p),
    );
  }

  static Future<void> _newPocket(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: LumoColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => const _NewPocketSheet(),
    );
  }
}

class RoundUpTile extends StatelessWidget {
  const RoundUpTile({super.key, required this.wallet});
  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    final target = wallet.pockets.isEmpty ? 'a pocket' : wallet.pockets.first.name;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: LumoColors.line)),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: LumoColors.lime.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(15)),
            child: const Icon(Icons.auto_awesome_rounded, color: LumoColors.lime),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Auto round-up', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 3),
                Text('Send Rp37.500 → Rp2.500 saved to $target', style: LumoText.label),
              ],
            ),
          ),
          Switch(
            value: wallet.roundUp,
            activeThumbColor: LumoColors.bg,
            activeTrackColor: LumoColors.lime,
            onChanged: (_) {
              HapticFeedback.selectionClick();
              wallet.toggleRoundUp();
            },
          ),
        ],
      ),
    );
  }
}

class PocketTile extends StatelessWidget {
  const PocketTile({super.key, required this.pocket, required this.hidden, this.onTap});
  final Pocket pocket;
  final bool hidden;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = pocket;
    return Pressable(
      scale: 0.97,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: LumoColors.line)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(p.emoji, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 12),
                Expanded(child: Text(p.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                Text('${(p.progress * 100).round()}%', style: TextStyle(color: p.color, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: p.progress),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => LinearProgressIndicator(value: v, minHeight: 8, backgroundColor: LumoColors.surfaceHi, color: p.color),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(hidden ? 'Rp ••••' : rupiah(p.saved), style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('  of ${hidden ? '••••' : rupiah(p.target)}', style: LumoText.label),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MoveSheet extends StatefulWidget {
  const _MoveSheet({required this.pocket});
  final Pocket pocket;

  @override
  State<_MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState extends State<_MoveSheet> {
  bool _in = true;
  double _amount = 100000;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    final p = widget.pocket;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: LumoColors.line, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 18),
          Text('${p.emoji}  ${p.name}', style: LumoText.title),
          const SizedBox(height: 4),
          Text('${rupiah(p.saved)} saved · ${rupiah((p.target - p.saved).clamp(0, double.infinity))} to go', style: LumoText.label),
          const SizedBox(height: 18),
          Row(
            children: [
              for (final dir in [true, false])
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _in = dir;
                      _error = null;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: EdgeInsets.only(right: dir ? 6 : 0, left: dir ? 0 : 6),
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _in == dir ? LumoColors.lime : LumoColors.bg,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Text(dir ? 'Add money' : 'Withdraw',
                          style: TextStyle(fontWeight: FontWeight.w600, color: _in == dir ? LumoColors.bg : LumoColors.mute)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Center(child: Text(rupiah(_amount), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w300, letterSpacing: -1.2))),
          Slider(
            value: _amount,
            min: 50000,
            max: 2000000,
            divisions: 39,
            activeColor: p.color,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              setState(() {
                _amount = v;
                _error = null;
              });
            },
          ),
          Center(
            child: Text(_error ?? (_in ? 'From ${w.card.name} · ${rupiah(w.card.balance)}' : 'Back to ${w.card.name}'),
                style: LumoText.label.copyWith(color: _error != null ? LumoColors.coral : LumoColors.mute)),
          ),
          const SizedBox(height: 18),
          Pressable(
            onTap: () {
              final ok = w.movePocket(p, _in ? _amount : -_amount);
              if (ok) {
                HapticFeedback.heavyImpact();
                Navigator.of(context).pop();
              } else {
                HapticFeedback.heavyImpact();
                setState(() => _error = _in ? 'Not enough balance on ${w.card.name}' : 'Pocket only has ${rupiah(p.saved)}');
              }
            },
            child: Container(
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: LumoColors.ink, borderRadius: BorderRadius.circular(28)),
              child: Text(_in ? 'Move to pocket' : 'Withdraw to card', style: const TextStyle(color: LumoColors.bg, fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewPocketSheet extends StatefulWidget {
  const _NewPocketSheet();

  @override
  State<_NewPocketSheet> createState() => _NewPocketSheetState();
}

class _NewPocketSheetState extends State<_NewPocketSheet> {
  final _name = TextEditingController();
  String _emoji = '🎯';
  double _target = 5000000;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(22, 12, 22, 28 + inset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: LumoColors.line, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 18),
          const Text('New pocket', style: LumoText.title),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              for (final e in const ['🎯', '🏠', '🚗', '🎓', '💍', '🎮', '✈️', '🐶'])
                GestureDetector(
                  onTap: () => setState(() => _emoji = e),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: LumoColors.bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _emoji == e ? LumoColors.lime : LumoColors.line),
                    ),
                    child: Text(e, style: const TextStyle(fontSize: 20)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Pocket name, e.g. Wedding',
              filled: true,
              fillColor: LumoColors.bg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),
          Text('Goal · ${rupiah(_target)}', style: LumoText.label),
          Slider(
            value: _target,
            min: 1000000,
            max: 50000000,
            divisions: 49,
            activeColor: LumoColors.lime,
            onChanged: (v) => setState(() => _target = v),
          ),
          const SizedBox(height: 8),
          Pressable(
            onTap: _name.text.trim().isEmpty
                ? null
                : () {
                    WalletScope.read(context).addPocket(_name.text.trim(), _emoji, _target);
                    HapticFeedback.mediumImpact();
                    Navigator.of(context).pop();
                  },
            child: Container(
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _name.text.trim().isEmpty ? LumoColors.surfaceHi : LumoColors.lime, borderRadius: BorderRadius.circular(28)),
              child: Text('Create pocket',
                  style: TextStyle(color: _name.text.trim().isEmpty ? LumoColors.mute : LumoColors.bg, fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
