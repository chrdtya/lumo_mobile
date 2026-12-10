import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/wallet.dart';
import '../ui/theme.dart';
import '../ui/widgets/pressable.dart';
import 'pockets_screen.dart';
import 'schedule_screen.dart';
import 'split_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const accountNo = '8821 0042 1937';

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(22, 0, 22, 110),
        backgroundColor: LumoColors.surfaceHi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(22, MediaQuery.paddingOf(context).top + 14, 22, 130),
      children: [
        const Text('Profile', style: LumoText.title),
        const SizedBox(height: 22),
        Row(
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [LumoColors.violet, LumoColors.sky])),
              child: const Center(child: Text('RB', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.white))),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Raditya Bagas', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('@raditya · Lumo ID', style: LumoText.label.copyWith(fontSize: 13)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: LumoColors.gold.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(100)),
                    child: const Text('★ Gold member', style: TextStyle(color: LumoColors.gold, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Pressable(
          scale: 0.97,
          onTap: () {
            Clipboard.setData(const ClipboardData(text: accountNo));
            _toast(context, 'Account number copied');
          },
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: LumoColors.line)),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('LUMO ACCOUNT NUMBER', style: LumoText.caps),
                      SizedBox(height: 6),
                      Text(accountNo, style: TextStyle(fontSize: 20, letterSpacing: 1.2, fontWeight: FontWeight.w500)),
                      SizedBox(height: 4),
                      Text('Share it to receive money from any bank', style: LumoText.label),
                    ],
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: LumoColors.lime.withValues(alpha: 0.14), shape: BoxShape.circle),
                  child: const Icon(Icons.copy_rounded, color: LumoColors.lime, size: 20),
                ),
              ],
            ),
          ),
        ),
        _section('MONEY'),
        _tile(
          icon: Icons.savings_rounded,
          color: LumoColors.sky,
          title: 'Pockets',
          sub: '${w.pockets.length} goals · ${w.hidden ? '••••' : rupiah(w.pocketTotal)} saved',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PocketsScreen())),
        ),
        _tile(
          icon: Icons.call_split_rounded,
          color: LumoColors.gold,
          title: 'Split bill',
          sub: '${w.splits.expand((b) => b.shares).where((s) => !s.paid).length} friends still owe you',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SplitScreen())),
        ),
        _tile(
          icon: Icons.event_repeat_rounded,
          color: LumoColors.coral,
          title: 'Scheduled transfers',
          sub: '${w.schedules.where((s) => s.active).length} active · rent, bills, allowance',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScheduleScreen())),
        ),
        _switchTile(
          icon: Icons.auto_awesome_rounded,
          color: LumoColors.lime,
          title: 'Auto round-up',
          sub: 'Spare change goes to your first pocket',
          value: w.roundUp,
          onChanged: w.toggleRoundUp,
        ),
        _tile(icon: Icons.credit_card_rounded, color: LumoColors.violet, title: 'My cards', sub: '${w.cards.length} cards · ${w.cards.where((c) => c.frozen).length} frozen'),
        _section('SECURITY'),
        _switchTile(
          icon: Icons.fingerprint_rounded,
          color: LumoColors.coral,
          title: 'Biometric login',
          sub: 'Unlock with Face ID / fingerprint',
          value: w.biometric,
          onChanged: w.toggleBiometric,
        ),
        _switchTile(
          icon: Icons.visibility_off_rounded,
          color: LumoColors.gold,
          title: 'Hide balances',
          sub: 'Mask amounts across the app',
          value: w.hidden,
          onChanged: w.toggleHidden,
        ),
        _tile(icon: Icons.pin_rounded, color: LumoColors.sky, title: 'Change PIN', onTap: () => _toast(context, 'Change PIN is coming soon')),
        _section('SUPPORT'),
        _tile(icon: Icons.help_outline_rounded, color: LumoColors.mute, title: 'Help center', onTap: () => _toast(context, 'Opening help center…')),
        _tile(icon: Icons.description_outlined, color: LumoColors.mute, title: 'Terms & privacy', onTap: () => _toast(context, 'Opening terms…')),
        const SizedBox(height: 18),
        Center(child: Text('Lumo 1.0.0 · Demo build', style: LumoText.label.copyWith(fontSize: 11))),
      ],
    );
  }

  Widget _section(String t) => Padding(padding: const EdgeInsets.fromLTRB(4, 28, 0, 10), child: Text(t, style: LumoText.caps));

  Widget _icon(IconData icon, Color color) => Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, color: color, size: 21),
      );

  Widget _tile({required IconData icon, required Color color, required String title, String? sub, VoidCallback? onTap}) {
    return Pressable(
      scale: 0.98,
      onTap: onTap ?? () {},
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            _icon(icon, color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  if (sub != null) ...[const SizedBox(height: 2), Text(sub, style: LumoText.label)],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: LumoColors.mute),
          ],
        ),
      ),
    );
  }

  Widget _switchTile({required IconData icon, required Color color, required String title, required String sub, required bool value, required VoidCallback onChanged}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          _icon(icon, color),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(sub, style: LumoText.label),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: LumoColors.bg,
            activeTrackColor: LumoColors.lime,
            onChanged: (_) {
              HapticFeedback.selectionClick();
              onChanged();
            },
          ),
        ],
      ),
    );
  }
}
