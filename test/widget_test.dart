import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:acordia/screens/chords_setup_screen.dart';
import 'package:acordia/screens/home_screen.dart';
import 'package:acordia/screens/library_screen.dart';
import 'package:acordia/theme/app_theme.dart';

void main() {
  testWidgets('La pantalla de inicio muestra la marca y los accesos',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
    );
    await tester.pump();

    // Identidad de marca.
    expect(find.text(AppTheme.appName), findsOneWidget);
    expect(find.text(AppTheme.tagline), findsOneWidget);

    // Accesos.
    expect(find.text('¿Qué practicamos hoy?'), findsOneWidget);
    expect(find.text('A tocar acordes'), findsOneWidget);
    expect(find.text('Afinador'), findsOneWidget);

    // Canciones ya tiene su acceso propio (Árbol 6).
    expect(find.text('Tus canciones'), findsOneWidget);

    // La lista es perezosa: hay que bajar hasta la última tarjeta.
    await tester.scrollUntilVisible(
      find.text('Tus logros'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tus logros'), findsOneWidget);
  });

  testWidgets('No hay barra inferior de secciones', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
    );
    await tester.pump();

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('Practicar abre la pantalla de acordes, y se puede volver',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
    );
    await tester.pump();

    await tester.tap(find.text('A tocar acordes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ChordsSetupScreen), findsOneWidget);

    // Y hay botón de volver, porque la pantalla va empujada sobre la de inicio.
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('Tus canciones abre la biblioteca, y se puede volver',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
    );
    await tester.pump();

    await tester.tap(find.text('Tus canciones'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(LibraryScreen), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });
}
