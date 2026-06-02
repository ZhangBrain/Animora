// Smoke test for Animora Studio app.

import 'package:flutter_test/flutter_test.dart';

import 'package:studio/main.dart';

void main() {
  testWidgets('App boots and shows the Animora Studio shell',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AnimoraStudioApp());
    await tester.pump();

    expect(find.text('Animora Studio'), findsOneWidget);
  });
}
