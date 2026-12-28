import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:garongdex/screens/login_screen.dart';
import 'package:garongdex/theme/app_theme.dart';

void main() {
  testWidgets('LoginScreen renders branding and validates empty inputs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const LoginScreen(),
      ),
    );

    expect(find.text('GarongDex'), findsOneWidget);
    expect(
      find.text('Kenali, Data, dan Lestarikan Satwa di Sekitar Kita'),
      findsOneWidget,
    );
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);

    // Tekan tombol login tanpa mengisi input
    await tester.tap(find.text('Masuk ke GarongDex'));
    await tester.pump();

    expect(find.text('Username wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });
}
