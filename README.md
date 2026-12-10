# Lumo — premium e-wallet (Flutter FE)

Front-end only, dummy data, no extra packages.

## Run (macOS + iOS Simulator)

```bash
cd lumo
flutter create . --platforms=ios,android   # generates the native folders
flutter pub get
open -a Simulator
flutter run
```

**Demo PIN: `123456`**, or tap the fingerprint key to simulate biometrics.

## Features

| Screen | What to try |
|---|---|
| Splash → PIN | Haptic keypad, dots shake red on a wrong PIN, fingerprint fills the PIN automatically |
| Home | Rolling balance digits, eye icon hides all amounts, 3D card carousel (swipe), tap a card to flip it, long-press to open it |
| Card detail | Drag the card to tilt it (holographic sheen follows), freeze toggle (frost overlay), monthly limit slider with rolling number, "Show card details" asks for the PIN |
| Cards tab | Wallet-style stack: tap to pull a card out, tap again to open |
| Send (lime button) | Toggle **Lumo user** (free, pick a contact) or **Other bank** (pick BCA/BRI/Mandiri/…, type the account number, "Check account" verifies the holder name, Rp2.500 BI-FAST fee). Then type an amount, slide to send → notes and coins fly to the contact, then an animated success receipt; balance updates everywhere |
| Pockets | Savings goals with progress bars; add/withdraw money, create new pockets. **Auto round-up**: every transfer rounds up to the next Rp10.000 and the change goes to your first pocket (shown on the receipt) |
| Split bill (home) | Pick friends + total → equal shares. Card shows who paid (✓) and who still owes (⏱). "Remind everyone" → a friend pays a few seconds later (demo); "Paid in cash" marks it manually. Money lands on the active card |
| Scheduled (Send → calendar icon, or Profile) | Monthly transfers like rent on the 1st: pick contact, amount, day 1–28; pause/resume, "Pay now", delete; shows next run date |
| QRIS (home) | Simulated scanner (no camera package) detects a demo merchant after ~2.5 s or via "From gallery"; type amount, slide to pay, receipt with round-up. "My QR" shows your receive code |
| Profile | Copyable account number, Pockets, round-up / biometric / hide-balance switches |
| Insights | Week/Month toggle, drag across the line chart to scrub daily spend, tap donut segments or category rows |

## Structure

```
lib/
  main.dart                 app + splash/PIN gate
  data/models.dart          cards, transactions, contacts, seed data
  state/wallet.dart         ChangeNotifier + InheritedNotifier scope
  ui/theme.dart             colours, text styles, rupiah formatter
  ui/widgets/               bank_card (3D), rolling_number, pressable, txn_tile
  screens/                  splash, pin, root_shell, home, cards, card_detail, transfer, stats
```

Requires Flutter 3.27+ (uses `Color.withValues`).
