import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/wallet.dart';
import '../ui/theme.dart';
import '../ui/widgets/bank_card.dart';
import 'card_detail_screen.dart';

/// Wallet-style stack: cards overlap; tap one to lift it out, tap again to open it.
class CardsScreen extends StatefulWidget {
  const CardsScreen({super.key});

  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  int? _lifted;

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final cardW = math.min(width - 44, 380.0);
    final cardH = cardW / kCardRatio;
    const peek = 74.0;
    final n = w.cards.length;
    final stackH = cardH + peek * (n - 1) + 40;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(22, MediaQuery.paddingOf(context).top + 14, 22, 140),
      children: [
        Row(
          children: [
            const Text('My cards', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600, letterSpacing: -1)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(100), border: Border.all(color: LumoColors.line)),
              child: const Row(
                children: [
                  Icon(Icons.add_rounded, size: 18, color: LumoColors.lime),
                  SizedBox(width: 4),
                  Text('New card', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(_lifted == null ? 'Tap a card to pull it out' : 'Tap again to open · tap elsewhere to put back', style: LumoText.label),
        const SizedBox(height: 26),
        GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => setState(() => _lifted = null),
          child: SizedBox(
            height: stackH + (_lifted == null ? 0 : cardH * 0.4),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < n; i++) _positioned(context, w, i, cardW, cardH, peek),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        _summary(w),
      ],
    );
  }

  Widget _positioned(BuildContext context, Wallet w, int i, double cardW, double cardH, double peek) {
    double top = i * peek;
    double scale = 1;
    if (_lifted != null) {
      if (i == _lifted) {
        top = 0;
      } else {
        final rank = i < _lifted! ? i : i - 1;
        top = cardH + 26 + rank * 22.0;
        scale = 0.92 - rank * 0.03;
      }
    }
    final card = w.cards[i];
    return AnimatedPositioned(
      key: ValueKey(card.id),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
      top: top,
      left: 0,
      right: 0,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        scale: scale,
        alignment: Alignment.topCenter,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            if (_lifted == i) {
              Navigator.of(context).push(PageRouteBuilder(
                transitionDuration: const Duration(milliseconds: 550),
                pageBuilder: (_, a, __) => FadeTransition(opacity: a, child: CardDetailScreen(card: card)),
              ));
            } else {
              setState(() => _lifted = i);
            }
          },
          child: Center(child: Hero(tag: 'card-${card.id}', child: BankCard3D(card: card, width: cardW, interactive: false))),
        ),
      ),
    );
  }

  Widget _summary(Wallet w) {
    final c = _lifted == null ? null : w.cards[_lifted!];
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: c == null
          ? Row(
              key: const ValueKey('all'),
              children: [
                _stat('Cards', '${w.cards.length}'),
                const SizedBox(width: 10),
                _stat('Total', rupiah(w.total)),
                const SizedBox(width: 10),
                _stat('Frozen', '${w.cards.where((e) => e.frozen).length}'),
              ],
            )
          : Row(
              key: ValueKey(c.id),
              children: [
                _stat('Balance', rupiah(c.balance)),
                const SizedBox(width: 10),
                _stat('Limit', rupiah(c.limit)),
                const SizedBox(width: 10),
                _stat('Status', c.frozen ? 'Frozen' : 'Active'),
              ],
            ),
    );
  }

  Widget _stat(String a, String b) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: LumoColors.line)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(a.toUpperCase(), style: LumoText.caps.copyWith(fontSize: 10)),
              const SizedBox(height: 6),
              FittedBox(fit: BoxFit.scaleDown, child: Text(b, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
            ],
          ),
        ),
      );
}
