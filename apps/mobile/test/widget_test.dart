import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:threadloop_mobile/features/authentication/role_selection_screen.dart';

void main() {
  testWidgets('RoleSelectionScreen renders Manufacturers, Recyclers, Collector, and Admin',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RoleSelectionScreen(),
      ),
    );

    expect(find.text('Manufacturers'), findsOneWidget);
    expect(find.text('Recyclers'), findsOneWidget);
    expect(find.text('NGO'), findsNothing);
    expect(find.text('Collector'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
  });
}
