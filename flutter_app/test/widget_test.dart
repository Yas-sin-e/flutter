import 'package:auth/login.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App initialization test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MaterialApp(
      home: Login(),
    ));

    // Verify Login widget renders.
    expect(find.byType(Login), findsOneWidget);
  });
}
