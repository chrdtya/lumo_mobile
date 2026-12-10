import 'package:flutter/material.dart';
import '../data/models.dart';
import '../ui/theme.dart';

class Wallet extends ChangeNotifier {
  final List<WalletCard> cards = Seed.cards();
  final List<Txn> txns = Seed.txns();
  final List<double> daily = Seed.daily();
  final List<Pocket> pockets = Seed.pockets();

  /// Friends, including ones added later and guests (non-Lumo users).
  final List<Contact> contacts = [...Seed.contacts];

  /// Friends who can receive transfers (guests excluded).
  List<Contact> get friends => contacts.where((c) => !c.guest).toList();

  void addContact(Contact c) {
    if (contacts.contains(c)) return;
    contacts.add(c);
    notifyListeners();
  }
  final List<SplitBill> splits = Seed.splits();
  final List<Schedule> schedules = Seed.schedules();
  int activeCard = 0;
  bool hidden = false;
  bool roundUp = true;
  bool biometric = true;

  /// Interbank transfer fee (BI-FAST). Lumo to Lumo is free.
  static const interbankFee = 2500.0;

  double get pocketTotal => pockets.fold(0.0, (s, p) => s + p.saved);

  /// How much a payment of [amount] would round up to the next Rp10.000.
  static double roundUpOf(double amount) {
    final r = (amount / 10000).ceil() * 10000 - amount;
    return r;
  }

  WalletCard get card => cards[activeCard];
  double get total => cards.fold(0.0, (s, c) => s + c.balance);

  double get monthSpend => daily.fold(0.0, (s, v) => s + v);

  Map<Category, double> get byCategory {
    final m = <Category, double>{};
    for (final c in Categories.spending) {
      m[c] = 0.0;
    }
    for (final t in txns) {
      if (t.amount < 0 && m.containsKey(t.category)) m[t.category] = m[t.category]! + -t.amount;
    }
    return m;
  }

  void setActive(int i) {
    if (i == activeCard) return;
    activeCard = i;
    notifyListeners();
  }

  void toggleHidden() {
    hidden = !hidden;
    notifyListeners();
  }

  void toggleFreeze(WalletCard c) {
    c.frozen = !c.frozen;
    notifyListeners();
  }

  void setLimit(WalletCard c, double v) {
    c.limit = v;
    notifyListeners();
  }

  double feeFor(Contact to) => to.isExternal ? interbankFee : 0;

  /// Returns the round-up amount that was moved into a pocket (0 if none), or null if the transfer failed.
  double? send(Contact to, double amount, String note, {Category category = Categories.transfer}) {
    final c = card;
    final fee = feeFor(to);
    if (c.frozen || amount <= 0 || amount + fee > c.balance) return null;
    c.balance -= amount + fee;
    final where = to.isExternal ? '${to.bank} · ${to.handle}' : 'Lumo · ${to.handle}';
    txns.insert(
      0,
      Txn(
        title: to.name,
        subtitle: [if (note.isNotEmpty) note, where, if (fee > 0) 'fee ${rupiah(fee)}'].join(' · '),
        amount: -(amount + fee),
        category: category,
        date: DateTime.now(),
      ),
    );
    daily[daily.length - 1] = daily.last + amount;
    final saved = _applyRoundUp(amount);
    notifyListeners();
    return saved;
  }

  double _applyRoundUp(double amount) {
    final c = card;
    if (!roundUp || pockets.isEmpty) return 0;
    final r = roundUpOf(amount);
    if (r <= 0 || r > c.balance) return 0;
    c.balance -= r;
    pockets.first.saved += r;
    return r;
  }

  /// Pay a QRIS merchant. Returns the round-up saved, or null if it failed.
  double? payQris(Merchant m, double amount, {Category? category}) {
    final c = card;
    if (c.frozen || amount <= 0 || amount > c.balance) return null;
    c.balance -= amount;
    txns.insert(0, Txn(title: m.name, subtitle: 'QRIS · ${m.city}', amount: -amount, category: category ?? m.category, date: DateTime.now()));
    daily[daily.length - 1] = daily.last + amount;
    final saved = _applyRoundUp(amount);
    notifyListeners();
    return saved;
  }

  // ---- Split bill ----
  void createSplit(String title, double total, List<Contact> friends, {bool includeMe = true}) {
    final people = friends.length + (includeMe ? 1 : 0);
    final each = (total / people / 100).ceil() * 100.0;
    splits.insert(
      0,
      SplitBill(id: 's${splits.length + 1}', title: title, total: total, date: DateTime.now(), shares: [for (final f in friends) SplitShare(f, each)]),
    );
    notifyListeners();
  }

  /// A friend paid their share: money lands on the active card.
  void markPaid(SplitBill b, SplitShare s) {
    if (s.paid) return;
    s.paid = true;
    card.balance += s.amount;
    txns.insert(0, Txn(title: s.contact.name, subtitle: 'Split · ${b.title}', amount: s.amount, category: Categories.income, date: DateTime.now()));
    notifyListeners();
  }

  void deleteSplit(SplitBill b) {
    splits.remove(b);
    notifyListeners();
  }

  // ---- Scheduled transfers ----
  void addSchedule(Contact to, double amount, int day, String note) {
    schedules.add(Schedule(id: 'r${schedules.length + 1}', to: to, amount: amount, day: day, note: note));
    notifyListeners();
  }

  void toggleSchedule(Schedule s) {
    s.active = !s.active;
    notifyListeners();
  }

  void deleteSchedule(Schedule s) {
    schedules.remove(s);
    notifyListeners();
  }

  /// Run a schedule now (demo). Returns false if the balance is short.
  bool runSchedule(Schedule s) {
    final ok = send(s.to, s.amount, '${s.note} · auto') != null;
    if (ok) {
      s.lastRun = DateTime.now();
      notifyListeners();
    }
    return ok;
  }

  void toggleRoundUp() {
    roundUp = !roundUp;
    notifyListeners();
  }

  void toggleBiometric() {
    biometric = !biometric;
    notifyListeners();
  }

  /// Move money between the active card and a pocket. Positive = into the pocket.
  bool movePocket(Pocket p, double amount) {
    final c = card;
    if (amount == 0) return false;
    if (amount > 0 && (c.frozen || amount > c.balance)) return false;
    if (amount < 0 && -amount > p.saved) return false;
    c.balance -= amount;
    p.saved += amount;
    txns.insert(
      0,
      Txn(
        title: amount > 0 ? 'To ${p.name}' : 'From ${p.name}',
        subtitle: 'Pocket ${p.emoji}',
        amount: -amount,
        category: Categories.savings,
        date: DateTime.now(),
      ),
    );
    notifyListeners();
    return true;
  }

  void addPocket(String name, String emoji, double target) {
    const colors = [LumoColors.lime, LumoColors.gold, LumoColors.coral, LumoColors.violet, LumoColors.sky];
    pockets.add(Pocket(id: 'p${pockets.length + 1}', name: name, emoji: emoji, target: target, saved: 0, color: colors[pockets.length % colors.length]));
    notifyListeners();
  }
}

class WalletScope extends InheritedNotifier<Wallet> {
  const WalletScope({super.key, required Wallet wallet, required super.child}) : super(notifier: wallet);
  static Wallet of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<WalletScope>()!.notifier!;
  static Wallet read(BuildContext context) => context.getInheritedWidgetOfExactType<WalletScope>()!.notifier!;
}
