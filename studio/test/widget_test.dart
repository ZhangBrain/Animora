// Smoke test for Animora Studio app.

import 'package:flutter_test/flutter_test.dart';

import 'package:studio/main.dart';

void main() {
  testWidgets('App boots and shows the Animora Studio shell',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AnimoraStudioApp(autoStartAgent: false));
    await tester.pump();

    expect(find.text('Prompt'), findsOneWidget);
    expect(find.text('Generate'), findsOneWidget);
  });
}
