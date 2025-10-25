// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:confidant/app/confidant_app.dart';

void main() {
  testWidgets('Confidant app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ConfidantApp());

    // Verify that the app title and main prompt are displayed.
    expect(find.text('Confidant - AI Coach'), findsOneWidget);
    expect(find.text('Choose Your Coaching Method'), findsOneWidget);
  });
}
