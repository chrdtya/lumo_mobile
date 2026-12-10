import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/models.dart';
import '../state/wallet.dart';
import '../ui/theme.dart';
import '../ui/widgets/bank_card.dart';
import '../ui/widgets/pressable.dart';
import '../ui/widgets/rolling_number.dart';
import 'pin_screen.dart';

class CardDetailScreen extends StatefulWidget {
  const CardDetailScreen({super.key, required this.card});
  final WalletCard card;

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  bool _reveal = false;

  Future<void> _askReveal() async {
    if (_reveal) {
      setState(() => _reveal = false);
      return;
    }
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => PinScreen(title: 'Show card details', subtitle: 'Confirm with your PIN', onUnlocked: () => Navigator.of(ctx).pop(true)),
      ),
    );
    if (ok == true && mounted) setState(() => _reveal = true);
  }

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    final c = widget.card;
    final width = MediaQuery.sizeOf(context).width;
    final cardW = math.min(width - 44, 380.0);
    final used = (c.limit * 0.38).clamp(0.0, c.limit);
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
                Text(c.name, style: LumoText.title.copyWith(fontSize: 18)),
                const Spacer(),
                const SizedBox(width: 44),
              ],
            ),
            const SizedBox(height: 34),
            Center(child: Hero(tag: 'card-${c.id}', child: BankCard3D(card: c, width: cardW, revealNumber: _reveal))),
            const SizedBox(height: 14),
            Center(child: Text('Drag to tilt · tap to flip', style: LumoText.label.copyWith(fontSize: 11))),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(26), border: Border.all(color: LumoColors.line)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('CARD BALANCE', style: LumoText.caps),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(padding: EdgeInsets.only(top: 4, right: 4), child: Text('Rp', style: TextStyle(fontSize: 16, color: LumoColors.mute))),
                      RollingText(rupiah(c.balance).substring(2), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w300, letterSpacing: -1)),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Text('Monthly limit', style: LumoText.body),
                      const Spacer(),
                      RollingText(rupiah(c.limit), style: LumoText.body.copyWith(fontWeight: FontWeight.w600), duration: const Duration(milliseconds: 400)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 6,
                      activeTrackColor: LumoColors.lime,
                      inactiveTrackColor: LumoColors.surfaceHi,
                      thumbColor: LumoColors.ink,
                      overlayColor: LumoColors.lime.withValues(alpha: 0.12),
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
                    ),
                    child: Slider(
                      min: 1000000,
                      max: 30000000,
                      divisions: 29,
                      value: c.limit.clamp(1000000.0, 30000000.0),
                      onChanged: (v) {
                        HapticFeedback.selectionClick();
                        w.setLimit(c, v);
                      },
                    ),
                  ),
                  Row(
                    children: [
                      Text('Used ${rupiah(used)}', style: LumoText.label),
                      const Spacer(),
                      Text('${(used / c.limit * 100).round()}%', style: LumoText.label),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _toggleRow(
              icon: Icons.ac_unit_rounded,
              color: LumoColors.sky,
              title: c.frozen ? 'Card frozen' : 'Freeze card',
              subtitle: c.frozen ? 'All payments are blocked' : 'Temporarily block all payments',
              value: c.frozen,
              onChanged: (_) {
                HapticFeedback.mediumImpact();
                w.toggleFreeze(c);
              },
            ),
            _actionRow(Icons.visibility_rounded, LumoColors.violet, _reveal ? 'Hide card details' : 'Show card details', 'Protected by your PIN', _askReveal),
            _actionRow(Icons.lock_reset_rounded, LumoColors.gold, 'Change PIN', 'Last changed 3 months ago', () {}),
            _actionRow(Icons.public_rounded, LumoColors.lime, 'Online payments', 'Enabled for e-commerce', () {}),
          ],
        ),
      ),
    );
  }

  Widget _toggleRow({required IconData icon, required Color color, required String title, required String subtitle, required bool value, required ValueChanged<bool> onChanged}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: value ? color.withValues(alpha: 0.5) : LumoColors.line)),
      child: Row(
        children: [
          _icon(icon, color),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: LumoText.body.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle, style: LumoText.label),
              ],
            ),
          ),
          Switch.adaptive(value: value, onChanged: onChanged, activeTrackColor: color),
        ],
      ),
    );
  }

  Widget _actionRow(IconData icon, Color color, String title, String subtitle, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Pressable(
        scale: 0.97,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: LumoColors.line)),
          child: Row(
            children: [
              _icon(icon, color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: LumoText.body.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: LumoText.label),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: LumoColors.mute),
            ],
          ),
        ),
      ),
    );
  }

  Widget _icon(IconData i, Color c) => Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
        child: Icon(i, color: c, size: 21),
      );
}
