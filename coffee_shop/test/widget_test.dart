import 'package:flutter_test/flutter_test.dart';
import 'package:coffee_shop/main.dart';

void main() {
  testWidgets('App loads onboarding screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const CoffeeShopApp());
    expect(find.text('Get Started'), findsOneWidget);
  });
}
