import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/pin_screen.dart';
import 'screens/root_shell.dart';
import 'screens/splash_screen.dart';
import 'state/wallet.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  runApp(const LumoApp());
}

class LumoApp extends StatefulWidget {
  const LumoApp({super.key});

  @override
  State<LumoApp> createState() => _LumoAppState();
}

class _LumoAppState extends State<LumoApp> {
  final Wallet _wallet = Wallet();

  @override
  void dispose() {
    _wallet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WalletScope(
      wallet: _wallet,
      child: MaterialApp(
        title: 'Lumo',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const _Gate(),
      ),
    );
  }
}

/// Splash → PIN → app.
class _Gate extends StatefulWidget {
  const _Gate();

  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  int _stage = 0;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (_stage == 0) {
      child = SplashScreen(key: const ValueKey(0), onDone: () => setState(() => _stage = 1));
    } else if (_stage == 1) {
      child = PinScreen(key: const ValueKey(1), onUnlocked: () => setState(() => _stage = 2));
    } else {
      child = const RootShell(key: ValueKey(2));
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 1.04, end: 1.0).animate(a), child: c),
      ),
      child: child,
    );
  }
}
