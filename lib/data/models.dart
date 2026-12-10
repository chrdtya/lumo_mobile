import 'package:flutter/material.dart';
import '../ui/theme.dart';

class WalletCard {
  WalletCard({
    required this.id,
    required this.name,
    required this.holder,
    required this.number,
    required this.expiry,
    required this.cvv,
    required this.balance,
    required this.colors,
    required this.network,
    this.frozen = false,
    this.limit = 15000000,
  });
  final String id;
  final String name;
  final String holder;
  final String number;
  final String expiry;
  final String cvv;
  double balance;
  final List<Color> colors;
  final String network;
  bool frozen;
  double limit;

  String get last4 => number.substring(number.length - 4);
  String get masked => '••••  ••••  ••••  $last4';
  String get spaced {
    final b = StringBuffer();
    for (var i = 0; i < number.length; i++) {
      if (i > 0 && i % 4 == 0) b.write('  ');
      b.write(number[i]);
    }
    return b.toString();
  }
}

class Category {
  const Category(this.name, this.icon, this.color);
  final String name;
  final IconData icon;
  final Color color;
}

class Categories {
  static const food = Category('Food & Drink', Icons.restaurant_rounded, LumoColors.coral);
  static const transport = Category('Transport', Icons.directions_car_rounded, LumoColors.sky);
  static const shopping = Category('Shopping', Icons.shopping_bag_rounded, LumoColors.violet);
  static const bills = Category('Bills', Icons.receipt_long_rounded, LumoColors.gold);
  static const income = Category('Income', Icons.south_west_rounded, LumoColors.lime);
  static const transfer = Category('Transfer', Icons.north_east_rounded, LumoColors.ink);
  static const savings = Category('Pockets', Icons.savings_rounded, LumoColors.sky);
  static const all = [food, transport, shopping, bills];

  /// What the user can tag a payment with; also what Insights counts as spending.
  static const spending = [food, transport, shopping, bills, transfer];
}

class Txn {
  Txn({required this.title, required this.subtitle, required this.amount, required this.category, required this.date});
  final String title;
  final String subtitle;
  final double amount;
  final Category category;
  final DateTime date;
}

class Contact {
  const Contact(this.name, this.handle, this.color, {this.bank, this.phone, this.guest = false});
  final String name;
  final String handle;
  final Color color;

  /// null = fellow Lumo user, otherwise the destination bank code (e.g. BCA).
  final String? bank;
  final String? phone;

  /// Not a Lumo user yet: can be billed in a split, but can't receive transfers.
  final bool guest;
  bool get isExternal => bank != null;
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.length >= 2 ? name.substring(0, 2).toUpperCase() : name.toUpperCase();
  }
}

class Bank {
  const Bank(this.code, this.name, this.color);
  final String code;
  final String name;
  final Color color;
}

/// A savings envelope with a goal. Round-ups from every payment land in the first one.
class Pocket {
  Pocket({required this.id, required this.name, required this.emoji, required this.target, required this.saved, required this.color});
  final String id;
  final String name;
  final String emoji;
  final double target;
  double saved;
  final Color color;
  double get progress => (saved / target).clamp(0.0, 1.0);
}

class SplitShare {
  SplitShare(this.contact, this.amount, {this.paid = false});
  final Contact contact;
  final double amount;
  bool paid;
}

/// A bill the user paid and is collecting back from friends.
class SplitBill {
  SplitBill({required this.id, required this.title, required this.total, required this.shares, required this.date});
  final String id;
  final String title;
  final double total;
  final List<SplitShare> shares;
  final DateTime date;
  double get collected => shares.where((s) => s.paid).fold(0.0, (a, s) => a + s.amount);
  double get owed => shares.fold(0.0, (a, s) => a + s.amount);
  int get paidCount => shares.where((s) => s.paid).length;
  bool get settled => shares.every((s) => s.paid);
}

/// A recurring monthly transfer.
class Schedule {
  Schedule({required this.id, required this.to, required this.amount, required this.day, required this.note, this.active = true, this.lastRun});
  final String id;
  final Contact to;
  final double amount;
  final int day;
  final String note;
  bool active;
  DateTime? lastRun;

  DateTime get nextRun {
    final now = DateTime.now();
    final thisMonth = DateTime(now.year, now.month, day);
    final ranThisMonth = lastRun != null && lastRun!.year == now.year && lastRun!.month == now.month;
    return (now.day <= day && !ranThisMonth) ? thisMonth : DateTime(now.year, now.month + 1, day);
  }
}

class Merchant {
  const Merchant(this.name, this.city, this.nmid, this.category);
  final String name;
  final String city;
  final String nmid;
  final Category category;
}

class Seed {
  static const merchants = [
    Merchant('Kopi Klotok', 'Sleman', 'ID1022145678912', Categories.food),
    Merchant('Indomaret Kaliurang', 'Yogyakarta', 'ID1020987654321', Categories.shopping),
    Merchant('Sate Klathak Pak Pong', 'Bantul', 'ID1023456123987', Categories.food),
    Merchant('Parkir Malioboro', 'Yogyakarta', 'ID1021777444555', Categories.transport),
  ];

  static List<SplitBill> splits() {
    final now = DateTime.now();
    return [
      SplitBill(
        id: 's1',
        title: '🍣 Sushi Tei night',
        total: 840000,
        date: now.subtract(const Duration(days: 2)),
        shares: [
          SplitShare(contacts[0], 210000, paid: true),
          SplitShare(contacts[1], 210000),
          SplitShare(contacts[2], 210000, paid: true),
        ],
      ),
    ];
  }

  static List<Schedule> schedules() => [
        Schedule(id: 'r1', to: contacts[3], amount: 1500000, day: 1, note: '🏠 Kos bulanan'),
        Schedule(id: 'r2', to: contacts[4], amount: 150000, day: 15, note: '📺 Netflix share', active: false),
      ];

  static const banks = [
    Bank('BCA', 'Bank Central Asia', Color(0xFF2F6BD9)),
    Bank('BRI', 'Bank Rakyat Indonesia', Color(0xFF1F5FA8)),
    Bank('BNI', 'Bank Negara Indonesia', Color(0xFFF07B22)),
    Bank('MANDIRI', 'Bank Mandiri', Color(0xFFF2C46B)),
    Bank('BSI', 'Bank Syariah Indonesia', Color(0xFF16A79A)),
    Bank('JAGO', 'Bank Jago', Color(0xFFFFA62B)),
    Bank('SEABANK', 'SeaBank Indonesia', Color(0xFFFF6B3D)),
    Bank('CIMB', 'CIMB Niaga', Color(0xFFC8243B)),
  ];

  /// Dummy account-name lookup: deterministic name from the account number.
  static String lookupName(String account) {
    const names = ['ANDI SAPUTRA', 'RINA KARTIKA', 'FAJAR NUGROHO', 'MAYA LESTARI', 'HENDRA WIJAYA', 'PUTRI AMELIA', 'GILANG RAMADHAN', 'DEWI SARTIKA'];
    final sum = account.codeUnits.fold<int>(0, (a, b) => a + b);
    return names[sum % names.length];
  }

  static List<Pocket> pockets() => [
        Pocket(id: 'p1', name: 'Emergency fund', emoji: '🛟', target: 10000000, saved: 3240000, color: LumoColors.sky),
        Pocket(id: 'p2', name: 'Bali trip', emoji: '🏝️', target: 6000000, saved: 4150000, color: LumoColors.coral),
        Pocket(id: 'p3', name: 'New laptop', emoji: '💻', target: 18000000, saved: 2700000, color: LumoColors.violet),
      ];

  static List<WalletCard> cards() => [
        WalletCard(
          id: 'c1',
          name: 'Lumo Black',
          holder: 'RADITYA BAGAS',
          number: '5412750012348821',
          expiry: '09/29',
          cvv: '418',
          balance: 24850000,
          colors: const [Color(0xFF1B1D24), Color(0xFF2B2F3A), Color(0xFF0E0F14)],
          network: 'mastercard',
        ),
        WalletCard(
          id: 'c2',
          name: 'Lumo Lime',
          holder: 'RADITYA BAGAS',
          number: '4716330098761043',
          expiry: '03/28',
          cvv: '207',
          balance: 6420500,
          colors: const [Color(0xFFD7FA6E), Color(0xFFA9DB3C), Color(0xFF6FA61F)],
          network: 'visa',
          limit: 8000000,
        ),
        WalletCard(
          id: 'c3',
          name: 'Lumo Aurora',
          holder: 'RADITYA BAGAS',
          number: '5244019955207734',
          expiry: '12/30',
          cvv: '993',
          balance: 1275000,
          colors: const [Color(0xFF8B7CFF), Color(0xFF5BC8F2), Color(0xFFFF7A6B)],
          network: 'mastercard',
          limit: 5000000,
        ),
      ];

  static const contacts = [
    Contact('Nadia Putri', '@nadiap', Color(0xFFFF7A6B), phone: '081234560001'),
    Contact('Bima Arya', '@bimaarya', Color(0xFF5BC8F2), phone: '081234560002'),
    Contact('Sekar Ayu', '@sekar.ayu', Color(0xFF8B7CFF), phone: '081234560003'),
    Contact('Dimas Rizky', '@dimasr', Color(0xFFF2C46B), phone: '081234560004'),
    Contact('Laras Wening', '@laras', Color(0xFFC9F25B), phone: '081234560005'),
    Contact('Yoga Pratama', '@yogap', Color(0xFFFF9FD2), phone: '081234560006'),
  ];

  /// Other Lumo users who are not friends yet (dummy "server" directory).
  static const directory = [
    Contact('Rara Anindya', '@rara', Color(0xFF6BE0C1), phone: '081311112222'),
    Contact('Kevin Halim', '@kevinh', Color(0xFFFFB86B), phone: '085677778888'),
    Contact('Tiara Maharani', '@tiaram', Color(0xFFB79CFF), phone: '087755554444'),
  ];

  /// 0812…, 62812…, +62 812-… all become 0812…
  static String normalizePhone(String s) {
    var d = s.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('62')) d = '0${d.substring(2)}';
    if (d.startsWith('8')) d = '0$d';
    return d;
  }

  /// Find a Lumo user by phone number or @username.
  static Contact? findUser(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return null;
    for (final c in [...contacts, ...directory]) {
      if (q.startsWith('@') || RegExp(r'[a-z]').hasMatch(q)) {
        final h = q.startsWith('@') ? q : '@$q';
        if (c.handle.toLowerCase() == h) return c;
      } else if (c.phone != null && c.phone == normalizePhone(q)) {
        return c;
      }
    }
    return null;
  }

  static List<Txn> txns() {
    final now = DateTime.now();
    DateTime d(int daysAgo, int h) => DateTime(now.year, now.month, now.day - daysAgo, h, (daysAgo * 7) % 60);
    return [
      Txn(title: 'Kopi Selasar', subtitle: 'Kotabaru, Yogyakarta', amount: -38000, category: Categories.food, date: d(0, 9)),
      Txn(title: 'Gojek', subtitle: 'Ride · 6.2 km', amount: -24500, category: Categories.transport, date: d(0, 8)),
      Txn(title: 'Salary — PT Ciputra', subtitle: 'Monthly payroll', amount: 9500000, category: Categories.income, date: d(1, 7)),
      Txn(title: 'Tokopedia', subtitle: 'Mechanical keyboard', amount: -1249000, category: Categories.shopping, date: d(2, 21)),
      Txn(title: 'PLN Token', subtitle: '200 kWh', amount: -302500, category: Categories.bills, date: d(3, 19)),
      Txn(title: 'Mie Gacoan', subtitle: 'Dine in', amount: -56000, category: Categories.food, date: d(3, 13)),
      Txn(title: 'Nadia Putri', subtitle: 'Split bill — dinner', amount: 120000, category: Categories.transfer, date: d(4, 22)),
      Txn(title: 'Indihome', subtitle: 'Internet · 100 Mbps', amount: -385000, category: Categories.bills, date: d(5, 10)),
      Txn(title: 'Uniqlo', subtitle: 'Ambarrukmo Plaza', amount: -599000, category: Categories.shopping, date: d(6, 16)),
      Txn(title: 'TransJogja', subtitle: 'Top up', amount: -50000, category: Categories.transport, date: d(7, 7)),
    ];
  }

  /// Spending per day for the last 30 days (oldest first).
  static List<double> daily() {
    const base = [
      120, 85, 240, 60, 310, 95, 180, 70, 420, 150, 90, 260, 130, 55, 380,
      210, 75, 160, 290, 110, 65, 340, 190, 100, 1249, 140, 302, 220, 88, 62
    ];
    return base.map((e) => e * 1000.0).toList();
  }
}
