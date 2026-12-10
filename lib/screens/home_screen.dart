import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/wallet.dart';
import '../ui/theme.dart';
import '../ui/widgets/bank_card.dart';
import '../ui/widgets/pressable.dart';
import '../ui/widgets/rolling_number.dart';
import '../ui/widgets/txn_tile.dart';
import 'card_detail_screen.dart';
import 'pockets_screen.dart';
import 'qris_screen.dart';
import 'split_screen.dart';
import 'transfer_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onSeeStats});
  final VoidCallback onSeeStats;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final PageController _page = PageController(viewportFraction: 0.84);
  late final AnimationController _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();

  @override
  void dispose() {
    _page.dispose();
    _intro.dispose();
    super.dispose();
  }

  Widget _stagger(int i, Widget child) {
    final start = (i * 0.08).clamp(0.0, 0.7);
    final anim = CurvedAnimation(parent: _intro, curve: Interval(start, (start + 0.45).clamp(0.0, 1.0), curve: Curves.easeOutCubic));
    return AnimatedBuilder(
      animation: anim,
      builder: (context, c) => Opacity(opacity: anim.value, child: Transform.translate(offset: Offset(0, 30 * (1 - anim.value)), child: c)),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final cardW = math.min(width * 0.8, 360.0);
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
              child: _stagger(0, _header()),
            ),
          ),
        ),
        SliverToBoxAdapter(child: _stagger(1, _balance(w))),
        SliverToBoxAdapter(
          child: _stagger(
            2,
            SizedBox(
              height: cardW / kCardRatio + 56,
              child: PageView.builder(
                controller: _page,
                itemCount: w.cards.length,
                onPageChanged: (i) {
                  HapticFeedback.selectionClick();
                  w.setActive(i);
                },
                itemBuilder: (context, i) {
                  return AnimatedBuilder(
                    animation: _page,
                    builder: (context, child) {
                      double off = 0.0;
                      if (_page.hasClients && _page.position.haveDimensions) {
                        off = (_page.page ?? 0.0) - i;
                      } else {
                        off = (w.activeCard - i).toDouble();
                      }
                      final a = off.clamp(-1.0, 1.0);
                      final m = Matrix4.identity()
                        ..setEntry(3, 2, 0.0015)
                        ..rotateY(a * 0.55)
                        ..scale(1 - a.abs() * 0.12);
                      return Opacity(
                        opacity: (1 - a.abs() * 0.45).clamp(0.0, 1.0),
                        child: Transform(alignment: a > 0 ? Alignment.centerRight : Alignment.centerLeft, transform: m, child: child),
                      );
                    },
                    child: Center(
                      child: Hero(
                        tag: 'card-${w.cards[i].id}',
                        child: GestureDetector(
                          onLongPress: () {
                            HapticFeedback.mediumImpact();
                            Navigator.of(context).push(_fade(CardDetailScreen(card: w.cards[i])));
                          },
                          child: BankCard3D(card: w.cards[i], width: cardW, tiltable: false),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(child: _stagger(3, _dots(w))),
        SliverToBoxAdapter(child: _stagger(4, _actions(context))),
        SliverToBoxAdapter(child: _stagger(5, _spendCard(w))),
        SliverToBoxAdapter(child: _stagger(6, _pockets(w))),
        SliverToBoxAdapter(
          child: _stagger(
            7,
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 6),
              child: Row(
                children: [
                  const Text('Recent activity', style: LumoText.title),
                  const Spacer(),
                  Text('See all', style: LumoText.label.copyWith(color: LumoColors.lime, fontSize: 13)),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 130),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) => _stagger(8 + i, TxnTile(txn: w.txns[i], hidden: w.hidden)),
              childCount: math.min(6, w.txns.length),
            ),
          ),
        ),
      ],
    );
  }

  Widget _header() {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [LumoColors.violet, LumoColors.sky])),
          child: const Center(child: Text('RB', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.white))),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Good afternoon,', style: LumoText.label),
              SizedBox(height: 2),
              Text('Raditya', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        Pressable(
          onTap: () {},
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: LumoColors.surface, shape: BoxShape.circle, border: Border.all(color: LumoColors.line)),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.notifications_none_rounded, size: 22),
                Positioned(top: 11, right: 12, child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: LumoColors.coral, shape: BoxShape.circle))),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _balance(Wallet w) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 30, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('TOTAL BALANCE', style: LumoText.caps),
              const SizedBox(width: 8),
              Pressable(
                onTap: w.toggleHidden,
                child: Icon(w.hidden ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 16, color: LumoColors.mute),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: w.hidden
                ? const Text('Rp ••••••••', key: ValueKey('h'), style: LumoText.display)
                : Row(
                    key: const ValueKey('v'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(padding: EdgeInsets.only(top: 6, right: 4), child: Text('Rp', style: TextStyle(fontSize: 20, color: LumoColors.mute))),
                      RollingText(rupiah(w.total).substring(2), style: LumoText.display),
                    ],
                  ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: LumoColors.lime.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(100)),
                child: const Row(
                  children: [
                    Icon(Icons.trending_up_rounded, size: 14, color: LumoColors.lime),
                    SizedBox(width: 4),
                    Text('+12.4%', style: TextStyle(color: LumoColors.lime, fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Text('vs last month', style: LumoText.label),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dots(Wallet w) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < w.cards.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == w.activeCard ? 22 : 6,
            height: 6,
            decoration: BoxDecoration(color: i == w.activeCard ? LumoColors.lime : LumoColors.line, borderRadius: BorderRadius.circular(3)),
          ),
        const SizedBox(width: 12),
        Text('Tap to flip · hold for details', style: LumoText.label.copyWith(fontSize: 11)),
      ],
    );
  }

  Widget _actions(BuildContext context) {
    Widget a(IconData icon, String label, Color c, VoidCallback onTap) {
      return Pressable(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: c == LumoColors.lime ? c : LumoColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: c == LumoColors.lime ? null : Border.all(color: LumoColors.line),
                boxShadow: c == LumoColors.lime ? [BoxShadow(color: c.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 8))] : null,
              ),
              child: Icon(icon, color: c == LumoColors.lime ? LumoColors.bg : c, size: 26),
            ),
            const SizedBox(height: 8),
            Text(label, style: LumoText.label.copyWith(color: LumoColors.ink)),
          ],
        ),
      );
    }

    void send() => Navigator.of(context).push(_slideUp(const TransferScreen()));
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          a(Icons.north_east_rounded, 'Send', LumoColors.lime, send),
          a(Icons.call_split_rounded, 'Split bill', LumoColors.sky, () => Navigator.of(context).push(_slideUp(const SplitScreen()))),
          a(Icons.savings_rounded, 'Pockets', LumoColors.violet, () => Navigator.of(context).push(_slideUp(const PocketsScreen()))),
          a(Icons.qr_code_scanner_rounded, 'QRIS', LumoColors.gold, () => Navigator.of(context).push(_slideUp(const QrisScreen()))),
        ],
      ),
    );
  }

  Widget _pockets(Wallet w) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Pockets', style: LumoText.title),
              const SizedBox(width: 8),
              if (w.roundUp)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: LumoColors.lime.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(100)),
                  child: const Text('round-up on', style: TextStyle(color: LumoColors.lime, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              const Spacer(),
              Pressable(
                onTap: () => Navigator.of(context).push(_slideUp(const PocketsScreen())),
                child: Text('Manage', style: LumoText.label.copyWith(color: LumoColors.lime, fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              clipBehavior: Clip.none,
              itemCount: w.pockets.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final p = w.pockets[i];
                return Pressable(
                  scale: 0.96,
                  onTap: () => Navigator.of(context).push(_slideUp(const PocketsScreen())),
                  child: Container(
                    width: 150,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: LumoColors.line)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${p.emoji}  ${p.name}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                        const Spacer(),
                        Text(w.hidden ? 'Rp ••••' : rupiah(p.saved), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(value: p.progress, minHeight: 5, backgroundColor: LumoColors.surfaceHi, color: p.color),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _spendCard(Wallet w) {
    final last7 = w.daily.sublist(w.daily.length - 7);
    final maxV = last7.reduce(math.max);
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 0),
      child: Pressable(
        scale: 0.97,
        onTap: widget.onSeeStats,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: LumoColors.surface, borderRadius: BorderRadius.circular(26), border: Border.all(color: LumoColors.line)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('THIS WEEK', style: LumoText.caps),
                    const SizedBox(height: 8),
                    Text(w.hidden ? 'Rp ••••' : rupiah(last7.fold(0.0, (s, v) => s + v)), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: -0.6)),
                    const SizedBox(height: 6),
                    Text('Spent · tap for insights', style: LumoText.label.copyWith(fontSize: 12)),
                  ],
                ),
              ),
              SizedBox(
                height: 70,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: last7[i] / maxV),
                              duration: Duration(milliseconds: 700 + i * 80),
                              curve: Curves.easeOutBack,
                              builder: (context, v, _) => Container(
                                width: 10,
                                height: math.max(4.0, 46 * v.clamp(0.0, 1.0)),
                                decoration: BoxDecoration(color: i == 6 ? LumoColors.lime : LumoColors.surfaceHi, borderRadius: BorderRadius.circular(5)),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(days[i], style: LumoText.label.copyWith(fontSize: 10)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

PageRoute<T> _fade<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 550),
      reverseTransitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (context, a, b) => page,
      transitionsBuilder: (context, a, b, child) => FadeTransition(opacity: a, child: child),
    );

PageRoute<T> _slideUp<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 520),
      reverseTransitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (context, a, b) => page,
      transitionsBuilder: (context, a, b, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
        return SlideTransition(position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(c), child: child);
      },
    );
