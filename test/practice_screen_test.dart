import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/models/practice.dart';
import 'package:acordia/screens/chord_practice_screen.dart';
import 'package:acordia/screens/chords_setup_screen.dart';
import 'package:acordia/services/chord_library.dart';
import 'package:acordia/services/chord_service.dart';

ChordService _diskService() {
  final g = File('assets/chords/guitar.json').readAsStringSync();
  final p = File('assets/chords/piano.json').readAsStringSync();
  return ChordService(ChordLibrary.parse(guitarJson: g, pianoJson: p));
}

Widget _app(Widget home) => MaterialApp(home: home);

void main() {
  late ChordService service;
  setUpAll(() => service = _diskService());

  /// Deja pasar la transición entre pasos. No se puede usar `pumpAndSettle`:
  /// el fondo de la app tiene una animación que no para nunca.
  Future<void> settleStep(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('la configuración avanza paso a paso hasta poder empezar',
      (tester) async {
    await tester.pumpWidget(_app(ChordsSetupScreen(service: service)));
    await tester.pump();

    // La barra de pasos nombra los tres durante todo el flujo.
    expect(find.text('Instrumento'), findsOneWidget);
    expect(find.text('Modo'), findsOneWidget);
    expect(find.text('Qué acordes'), findsOneWidget);

    // Paso 1: elegir instrumento avanza solo.
    expect(find.text('¿Con qué vas a tocar?'), findsOneWidget);
    await tester.tap(find.text('Guitarra'));
    await settleStep(tester);

    // Paso 2: los modos son tarjetas elegibles.
    expect(find.text('Elige tu modo'), findsOneWidget);
    await tester.ensureVisible(find.text('Contrarreloj'));
    await tester.pump();
    await tester.tap(find.text('Contrarreloj'));
    await settleStep(tester);
    // Tocar el modo despliega su ficha; se confirma con el botón.
    await tester.tap(find.text('Elegir este modo'));
    await settleStep(tester);

    // Paso 3: categorías, recuento y botón de empezar.
    expect(find.text('¿Con qué acordes?'), findsOneWidget);
    expect(find.text('Empezar'), findsOneWidget);
    expect(find.textContaining('acordes en tu selección'), findsOneWidget);
    // El tiempo por acorde solo sale si el modo es contrarreloj.
    expect(find.text('Tiempo por acorde'), findsOneWidget);

    // Y se puede volver atrás.
    await tester.tap(find.text('Atrás'));
    await settleStep(tester);
    expect(find.text('Elige tu modo'), findsOneWidget);
  });

  testWidgets('descubrimiento avanza con "Siguiente"', (tester) async {
    await tester.pumpWidget(_app(ChordPracticeScreen(
      service: service,
      settings: const PracticeSettings(mode: PracticeMode.descubrimiento),
    )));
    await tester.pump();

    expect(find.textContaining('Acorde 1 de'), findsOneWidget);
    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    expect(find.textContaining('Acorde 2 de'), findsOneWidget);
  });

  testWidgets('hasta acertar cuenta los acordes hechos', (tester) async {
    await tester.pumpWidget(_app(ChordPracticeScreen(
      service: service,
      settings: const PracticeSettings(mode: PracticeMode.hastaAcertar),
    )));
    await tester.pump();

    expect(find.text('0 hechos'), findsOneWidget);
    await tester.tap(find.text('Lo tengo'));
    await tester.pump();
    expect(find.text('1 hechos'), findsOneWidget);
  });

  testWidgets('contrarreloj avanza solo al agotarse el tiempo', (tester) async {
    await tester.pumpWidget(_app(ChordPracticeScreen(
      service: service,
      settings: const PracticeSettings(
        mode: PracticeMode.contrarreloj,
        secondsPerChord: 3,
      ),
    )));
    await tester.pump();

    expect(find.text('0 hechos'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('1 hechos'), findsOneWidget);

    // Desmontar para cancelar el temporizador pendiente.
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
