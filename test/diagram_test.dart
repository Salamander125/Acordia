import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:acordia/models/chord_voicing.dart';
import 'package:acordia/widgets/guitar_chord_diagram.dart';
import 'package:acordia/widgets/piano_chord_diagram.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: Center(child: child)),
    ),
  );
  await tester.pump();
}

void main() {
  group('GuitarChordDiagram', () {
    testWidgets('dibuja un acorde abierto sin errores', (tester) async {
      const cMajor = GuitarVoicing(
        frets: [-1, 3, 2, 0, 1, 0],
        fingers: [0, 3, 2, 0, 1, 0],
        baseFret: 1,
        barres: [],
        capo: false,
        midi: [48, 52, 55, 60, 64],
      );
      await _pump(tester, const GuitarChordDiagram(voicing: cMajor));

      expect(find.byType(GuitarChordDiagram), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dibuja un acorde con cejilla sin errores', (tester) async {
      const fBarre = GuitarVoicing(
        frets: [1, 3, 3, 2, 1, 1],
        fingers: [1, 3, 4, 2, 1, 1],
        baseFret: 1,
        barres: [1],
        capo: true,
        midi: [41, 48, 53, 57, 60, 65],
      );
      await _pump(tester, const GuitarChordDiagram(voicing: fBarre));

      expect(tester.takeException(), isNull);
    });

    testWidgets('dibuja una posición alta (baseFret > 1) sin errores',
        (tester) async {
      const high = GuitarVoicing(
        frets: [-1, 1, 3, 3, 3, 1],
        fingers: [0, 1, 2, 3, 4, 1],
        baseFret: 3,
        barres: [1],
        capo: true,
        midi: [48, 55, 60, 64, 67],
      );
      await _pump(tester, const GuitarChordDiagram(voicing: high));

      expect(tester.takeException(), isNull);
    });
  });

  group('PianoChordDiagram', () {
    testWidgets('dibuja un acorde dentro de una octava sin errores',
        (tester) async {
      const cMajor = PianoVoicing(
        keys: ['C', 'E', 'G'],
        fingers: ['1', '3', '5'],
        midi: [60, 64, 67],
      );
      await _pump(tester, const PianoChordDiagram(voicing: cMajor));

      expect(find.byType(PianoChordDiagram), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dibuja un acorde que cruza octavas sin errores',
        (tester) async {
      const wide = PianoVoicing(
        keys: ['C', 'G', 'E'],
        fingers: ['1', '2', '5'],
        midi: [48, 55, 64],
      );
      await _pump(tester, const PianoChordDiagram(voicing: wide));

      expect(tester.takeException(), isNull);
    });

    testWidgets('tolera dato de dedo no numérico sin errores', (tester) async {
      const quirky = PianoVoicing(
        keys: ['C', 'Eb', 'G'],
        fingers: ['1', 'b3', '5'],
        midi: [60, 63, 67],
      );
      await _pump(tester, const PianoChordDiagram(voicing: quirky));

      expect(tester.takeException(), isNull);
    });
  });
}
