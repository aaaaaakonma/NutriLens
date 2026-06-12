import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/main.dart';

void main() {
  testWidgets('App loads splash screen smoke test', (
    WidgetTester tester,
  ) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const NutriLensApp());

    // Verify that the title "NutriLens" is displayed on the splash screen
    expect(find.text('NutriLens'), findsOneWidget);
    expect(find.text('AI Nutrition Scanner & Tracker'), findsOneWidget);
  });
}
