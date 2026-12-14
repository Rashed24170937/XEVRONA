import 'package:flutter_test/flutter_test.dart';
import 'package:xevrona_mobile/app.dart';

void main() {
  testWidgets('shows the XEVRONA foundation screen', (tester) async {
    await tester.pumpWidget(const XevronaApp());
    expect(find.text('XEVRONA'), findsOneWidget);
    expect(find.text('Shop the world, with ease'), findsOneWidget);
    expect(find.text('৳ BDT'), findsOneWidget);
    expect(find.text('Sign in / Create account'), findsOneWidget);
  });

  testWidgets('switches the welcome screen to Bengali', (tester) async {
    await tester.pumpWidget(const XevronaApp());
    await tester.tap(find.text('বাং'));
    await tester.pumpAndSettle();
    expect(find.text('বিশ্বজুড়ে কেনাকাটা, সহজে'), findsOneWidget);
  });
}
