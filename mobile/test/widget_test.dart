import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xevrona_mobile/app.dart';
import 'package:xevrona_mobile/features/settings/presentation/legal_information_screen.dart';

void main() {
  testWidgets('shows the XEVRONA marketplace dashboard', (tester) async {
    await tester.pumpWidget(const XevronaApp());
    await tester.pump();

    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('New Arrivals'), findsOneWidget);
    final appContext = tester.element(find.text('Overview').first);
    expect(
      Localizations.of<MaterialLocalizations>(
        appContext,
        MaterialLocalizations,
      ),
      isNotNull,
    );

    // ListView lazily builds children only when they enter the viewport.
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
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

  testWidgets('renders Terms of Service with the app localization scope',
      (tester) async {
    await tester.pumpWidget(const XevronaApp());
    await tester.pump();
    final context = tester.element(find.text('Overview').first);
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const LegalInformationScreen(
            kind: LegalInformationKind.terms,
            isBangla: false,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Terms of Service'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders Privacy Policy with the app localization scope',
      (tester) async {
    await tester.pumpWidget(const XevronaApp());
    await tester.pump();
    final context = tester.element(find.text('Overview').first);
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const LegalInformationScreen(
            kind: LegalInformationKind.privacy,
            isBangla: false,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Privacy Policy'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders License Information with the app localization scope',
      (tester) async {
    await tester.pumpWidget(const XevronaApp());
    await tester.pump();
    final context = tester.element(find.text('Overview').first);
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const LegalInformationScreen(
            kind: LegalInformationKind.licenses,
            isBangla: false,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('License Information'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
