import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/models.dart';
import '../state/wallet.dart';
import '../ui/theme.dart';
import '../ui/widgets/sheet.dart';

/// Find a Lumo user by phone number (or @username) and add them as a friend.
/// If nobody matches, the person can be added as a guest instead.
/// Pops with the added [Contact], or null if cancelled.
class AddFriendSheet extends StatefulWidget {
  const AddFriendSheet({super.key});

  @override
  State<AddFriendSheet> createState() => _AddFriendSheetState();
}

class _AddFriendSheetState extends State<AddFriendSheet> {
  final _query = TextEditingController();
  final _guestName = TextEditingController();
  bool _searching = false;
  bool _searched = false;
  Contact? _found;

  static const _guestColors = [LumoColors.gold, LumoColors.sky, LumoColors.coral, LumoColors.violet];

  @override
  void dispose() {
    _query.dispose();
    _guestName.dispose();
    super.dispose();
  }

  bool get _isPhone => !_query.text.contains('@') && !RegExp(r'[a-zA-Z]').hasMatch(_query.text);

  Future<void> _search() async {
    final q = _query.text.trim();
    if (q.length < 4) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _searching = true;
      _searched = false;
      _found = null;
    });
    await Future.delayed(const Duration(milliseconds: 700)); // pretend network call
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _searching = false;
      _searched = true;
      _found = Seed.findUser(q);
    });
  }

  void _add(Contact c) {
    WalletScope.read(context).addContact(c);
    HapticFeedback.heavyImpact();
    Navigator.of(context).pop(c);
  }

  void _addGuest() {
    final name = _guestName.text.trim();
    if (name.length < 2) return;
    final w = WalletScope.read(context);
    final phone = _isPhone ? Seed.normalizePhone(_query.text) : null;
    _add(Contact(
      name,
      phone ?? 'Guest',
      _guestColors[w.contacts.length % _guestColors.length],
      phone: phone,
      guest: true,
    ));
  }

  static String _maskPhone(String p) => p.length < 8 ? p : '${p.substring(0, 4)}••••${p.substring(p.length - 4)}';

  @override
  Widget build(BuildContext context) {
    final w = WalletScope.of(context);
    final already = _found != null && w.contacts.contains(_found);
    return SheetBody(
      title: 'Add a friend',
      subtitle: 'Search by phone number or @username',
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _query,
                autofocus: true,
                keyboardType: TextInputType.phone,
                onChanged: (_) => setState(() => _searched = false),
                onSubmitted: (_) => _search(),
                style: const TextStyle(fontSize: 17, letterSpacing: 0.5),
                decoration: InputDecoration(
                  hintText: '0812 3456 7890 or @rara',
                  hintStyle: const TextStyle(color: LumoColors.mute),
                  prefixIcon: const Icon(Icons.search_rounded, color: LumoColors.mute),
                  filled: true,
                  fillColor: LumoColors.bg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _searching ? null : _search,
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(color: _query.text.trim().length >= 4 ? LumoColors.lime : LumoColors.surfaceHi, borderRadius: BorderRadius.circular(18)),
                child: _searching
                    ? const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(strokeWidth: 2.4, color: LumoColors.bg))
                    : Icon(Icons.arrow_forward_rounded, color: _query.text.trim().length >= 4 ? LumoColors.bg : LumoColors.mute),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text('Try 081311112222 or @kevinh', style: LumoText.label.copyWith(fontSize: 11)),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: !_searched
              ? const SizedBox(key: ValueKey('idle'))
              : _found != null
                  ? _foundCard(_found!, already)
                  : _guestForm(),
        ),
      ],
    );
  }

  Widget _foundCard(Contact c, bool already) {
    return Column(
      key: ValueKey(c.handle),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: LumoColors.bg, borderRadius: BorderRadius.circular(20), border: Border.all(color: LumoColors.lime.withValues(alpha: 0.4))),
          child: Row(
            children: [
              Avatar(initials: c.initials, color: c.color, size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text(c.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 6),
                      const Icon(Icons.verified_rounded, size: 16, color: LumoColors.lime),
                    ]),
                    const SizedBox(height: 3),
                    Text('${c.handle} · ${_maskPhone(c.phone ?? '')}', style: LumoText.label),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton(label: already ? 'Already a friend · select' : 'Add ${c.name.split(' ').first}', onTap: () => _add(c)),
      ],
    );
  }

  Widget _guestForm() {
    return Column(
      key: const ValueKey('guest'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: LumoColors.gold.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              const Icon(Icons.person_search_rounded, color: LumoColors.gold, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'No Lumo user with ${_query.text.trim()}. Add them as a guest: they can pay you back via QRIS, bank transfer or cash.',
                  style: LumoText.label.copyWith(color: LumoColors.ink, fontSize: 12, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LumoField(controller: _guestName, hint: "Friend's name", onChanged: (_) => setState(() {})),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'Add as guest',
          color: LumoColors.gold,
          onTap: _guestName.text.trim().length < 2 ? null : _addGuest,
        ),
      ],
    );
  }
}
