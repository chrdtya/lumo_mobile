import 'package:flutter_test/flutter_test.dart';
import 'package:lumo/main.dart';

void main() {
  testWidgets('app boots', (tester) async {
    await tester.pumpWidget(const LumoApp());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
