import 'package:flutter_test/flutter_test.dart';
import 'package:xevrona_mobile/app.dart';

void main() {
  testWidgets('shows the XEVRONA marketplace dashboard', (tester) async {
    await tester.pumpWidget(const XevronaApp());
    await tester.pump();

    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Flash deals'), findsOneWidget);

    // The currency label sits below the first viewport in the dashboard list.
    await tester.ensureVisible(find.text('৳ BDT'));
    await tester.pump();

    expect(find.text('৳ BDT'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Shop'), findsOneWidget);
    expect(find.text('Cart'), findsOneWidget);
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
  });

  testWidgets('opens the shop tab from marketplace navigation', (tester) async {
    await tester.pumpWidget(const XevronaApp());
    await tester.pump();

    await tester.tap(find.text('Shop').last);
    await tester.pump();

    expect(find.text('Search products'), findsOneWidget);
  });
}
