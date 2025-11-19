// widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('Smoke test increment counter', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const AppApp());

    // Você pode ajustar os testes conforme sua UI real.
    // Como no exemplo não tem contador, vamos apenas testar se o AppCarregando aparece inicialmente.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Aguarda alguns frames para carregar
    await tester.pumpAndSettle();

    // Depois do loading, espera que a tela de usuário ou home seja mostrada
    expect(find.byType(Scaffold), findsWidgets);
  });
}
