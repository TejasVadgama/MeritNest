import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/app/app.dart';
import 'package:meritnest/app/app_controller.dart';
import 'package:meritnest/core/constants/app_strings.dart';
import 'package:meritnest/domain/enums/user_role.dart';

void main() {
  testWidgets(
      'Shows unified production AuthScreen with NO local demo workspace bypass',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MeritNestApp());

    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);
    expect(find.text('Register'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('Local Demo Workspace'), findsNothing);
    expect(find.text('Open Local Workspace'), findsNothing);
  });

  testWidgets('Student registration validates mismatched confirm password',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MeritNestApp());

    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Student registration only'),
      findsOneWidget,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full Name *'),
      'Test Student',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email Address *'),
      'student@school.edu',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password *'),
      'SecurePass123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm Password *'),
      'DifferentPass',
    );

    await tester.scrollUntilVisible(
      find.text('Create Student Account'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Create Student Account'));
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match.'), findsOneWidget);
  });

  testWidgets('Principal/HOD dashboard loads and exits cleanly',
      (WidgetTester tester) async {
    final controller = AppController();
    await controller.enterLocalWorkspace(role: UserRole.adminHod);
    await tester.pumpWidget(MeritNestApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Institutional Overview'), findsOneWidget);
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

    expect(find.text('Forgot password?'), findsOneWidget);
  });

  testWidgets('Teacher workspace restricts fee records module',
      (WidgetTester tester) async {
    final controller = AppController();
    await controller.enterLocalWorkspace(role: UserRole.teacherFaculty);
    await tester.pumpWidget(MeritNestApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Assigned Academic Scope'), findsOneWidget);
    expect(find.text('Fee Records'), findsNothing);
    expect(find.byIcon(Icons.account_balance_wallet_rounded), findsNothing);
  });
}
