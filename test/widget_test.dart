import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/app/app.dart';
import 'package:meritnest/core/constants/app_strings.dart';

void main() {
  testWidgets('Shows auth gate with honest Firebase status banner',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MeritNestApp());

    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.backendPendingTitle), findsOneWidget);
    expect(find.text('Continue as Admin / HOD'), findsOneWidget);
  });

  testWidgets('Admin can enter local workspace and sign back out',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MeritNestApp());

    await tester.ensureVisible(find.text('Continue as Admin / HOD'));
    await tester.tap(find.text('Continue as Admin / HOD'));
    await tester.pumpAndSettle();

    expect(find.text('Workspace Overview'), findsOneWidget);
    expect(find.text('Authorized Students'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings & System Status'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Exit Local Session'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit Local Session'));
    await tester.pumpAndSettle();

    expect(find.text('Open Local Workspace'), findsOneWidget);
  });

  testWidgets('Teacher workspace restricts fee records module',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MeritNestApp());

    await tester.tap(find.text('Teacher / Faculty'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Continue as Teacher / Faculty'));
    await tester.tap(find.text('Continue as Teacher / Faculty'));
    await tester.pumpAndSettle();

    expect(find.text('Fee Records'), findsNothing);
    expect(find.byIcon(Icons.account_balance_wallet_rounded), findsNothing);
  });
}
