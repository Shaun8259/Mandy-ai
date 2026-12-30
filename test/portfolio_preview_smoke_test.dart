import 'package:flutter_test/flutter_test.dart';
import 'package:mandy_ai/portfolio_main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('preview runs without sign-in and shows a sample reply',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MandyPortfolioApp());
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Portfolio preview'), findsOneWidget);
    final suggestion = find.text('Plan a cute date for us');
    await tester.ensureVisible(suggestion);
    await tester.tap(suggestion);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('sunset walk'), findsOneWidget);
  });
}
