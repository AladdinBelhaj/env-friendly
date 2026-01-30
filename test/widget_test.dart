import 'package:flutter_test/flutter_test.dart';

import 'package:projet/main.dart';

void main() {
  testWidgets('App startup smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const EcoGamesApp());

    // Verify that the main app widget is built.
    // Note: For more advanced tests that interact with services, you will need
    // to mock the dependencies initialized in main.dart (like Supabase).
    expect(find.byType(EcoGamesApp), findsOneWidget);
  });
}
