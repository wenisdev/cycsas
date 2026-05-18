import 'package:flutter_test/flutter_test.dart';

import 'package:cycsas/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login screen renders local sign in flow', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('CYCSAS'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Default local accounts'), findsOneWidget);
  });
}
