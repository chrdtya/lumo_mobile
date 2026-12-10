import 'package:flutter/material.dart';

class LumoColors {
  static const bg = Color(0xFF07080C);
  static const surface = Color(0xFF12141B);
  static const surfaceHi = Color(0xFF1A1D27);
  static const line = Color(0x1FFFFFFF);
  static const ink = Color(0xFFF3F1EC);
  static const mute = Color(0xFF8B8F9C);
  static const lime = Color(0xFFC9F25B);
  static const violet = Color(0xFF8B7CFF);
  static const coral = Color(0xFFFF7A6B);
  static const sky = Color(0xFF5BC8F2);
  static const gold = Color(0xFFF2C46B);
}

class LumoText {
  static const display = TextStyle(fontSize: 44, fontWeight: FontWeight.w300, letterSpacing: -1.6, height: 1.0, color: LumoColors.ink);
  static const title = TextStyle(fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.5, color: LumoColors.ink);
  static const body = TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: LumoColors.ink);
  static const label = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.4, color: LumoColors.mute);
  static const caps = TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.6, color: LumoColors.mute);
}

ThemeData buildTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: LumoColors.bg,
    colorScheme: base.colorScheme.copyWith(primary: LumoColors.lime, secondary: LumoColors.violet, surface: LumoColors.surface),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme: base.textTheme.apply(bodyColor: LumoColors.ink, displayColor: LumoColors.ink),
  );
}

String rupiah(num v, {bool sign = false}) {
  final neg = v < 0;
  final s = v.abs().round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  final prefix = neg ? '-' : (sign ? '+' : '');
  return '${prefix}Rp$buf';
}
