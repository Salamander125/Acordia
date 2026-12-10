import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:acordia/screens/home_screen.dart';
import 'package:acordia/theme/app_theme.dart';

void main() {
  testWidgets('La pantalla de inicio muestra la marca y los accesos',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: HomeScreen(onOpenSection: (_) {}),
      ),
    );
    await tester.pump();

    // Identidad de marca.
    expect(find.text(AppTheme.appName), findsOneWidget);
    expect(find.text(AppTheme.tagline), findsOneWidget);

    // Accesos a las secciones.
    expect(find.text('¿Qué practicamos hoy?'), findsOneWidget);
    expect(find.text('Canciones'), findsOneWidget);
    expect(find.text('Entrenador de acordes'), findsOneWidget);
    expect(find.text('Afinador'), findsOneWidget);
    // La lista es perezosa: hay que bajar hasta la última tarjeta.
    await tester.scrollUntilVisible(
      find.text('Tu progreso'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tu progreso'), findsOneWidget);
  });

  testWidgets('Pulsar un acceso navega a la sección correspondiente',
      (tester) async {
    int? navigatedTo;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: HomeScreen(onOpenSection: (i) => navigatedTo = i),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Entrenador de acordes'));
    expect(navigatedTo, 1);

    await tester.tap(find.text('Canciones'));
    expect(navigatedTo, 2);
  });
}
