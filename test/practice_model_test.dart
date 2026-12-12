import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/models/chord.dart';
import 'package:acordia/services/chord_library.dart';
import 'package:acordia/services/chord_service.dart';

void main() {
  group('Complejidad de las calidades', () {
    test('mayor y menor son base; dim/aug/extensiones, avanzadas', () {
      expect(complejidadDe('major'), ComplejidadCalidad.base);
      expect(complejidadDe('minor'), ComplejidadCalidad.base);
      expect(complejidadDe('dom7'), ComplejidadCalidad.intermedia);
      expect(complejidadDe('sus4'), ComplejidadCalidad.intermedia);
      expect(complejidadDe('dim7'), ComplejidadCalidad.avanzada);
      expect(complejidadDe('maj9'), ComplejidadCalidad.avanzada);
    });

    test('el dial tiene un peldaño por cada nivel de dificultad', () {
      expect(nivelesDial.length, ChordService.nivelesDificultad);
    });
  });

  group('ChordService (assets reales)', () {
    late ChordService service;

    setUpAll(() {
      final g = File('assets/chords/guitar.json').readAsStringSync();
      final p = File('assets/chords/piano.json').readAsStringSync();
      service = ChordService(ChordLibrary.parse(guitarJson: g, pianoJson: p));
    });

    group('dificultadDe puntúa por forma, no solo por tipo', () {
      test('está dentro del rango del dial', () {
        for (final q in ['major', 'dom7', 'dim7']) {
          final n = service.dificultadDe(Chord.named('C', q), guitar: true);
          expect(n, inInclusiveRange(1, ChordService.nivelesDificultad));
        }
      });

      test('un menor abierto (Em) es de lo más fácil', () {
        expect(service.dificultadDe(Chord.named('E', 'minor'), guitar: true), 1);
      });

      test('un mayor que solo sale con cejilla (F) es mucho más difícil', () {
        // Mismo "tipo" que el Do, pero cejilla: tiene que quedar más arriba.
        final f = service.dificultadDe(Chord.named('F', 'major'), guitar: true);
        final c = service.dificultadDe(Chord.named('C', 'major'), guitar: true);
        expect(f, greaterThanOrEqualTo(4));
        expect(f, greaterThan(c));
      });

      test('una séptima abierta (G7) no se dispara de nivel', () {
        expect(service.dificultadDe(Chord.named('G', 'dom7'), guitar: true),
            lessThanOrEqualTo(3));
      });

      test('un disminuido séptima cae arriba', () {
        expect(service.dificultadDe(Chord.named('C', 'dim7'), guitar: true),
            greaterThanOrEqualTo(4));
      });

      test('en piano no hay cejillas: un mayor cualquiera es de primeros', () {
        expect(
            service.dificultadDe(Chord.named('F', 'major'), guitar: false), 1);
      });
    });

    group('practiceChords (dial cumulativo)', () {
      test('el tope 1 solo trae acordes de dificultad 1', () {
        final chords = service.practiceChords(nivelMax: 1, guitar: true);
        expect(chords, isNotEmpty);
        for (final c in chords) {
          expect(service.dificultadDe(c, guitar: true), lessThanOrEqualTo(1));
        }
      });

      test('el nivel básico incluye el Do y deja fuera rarezas como Si♭m', () {
        final chords = service.practiceChords(nivelMax: 2, guitar: true);
        expect(chords.contains(Chord.named('C', 'major')), isTrue);
        expect(chords.contains(Chord.named('Bb', 'minor')), isFalse);
      });

      test('el tope 1 tampoco mete un Si♭ menor', () {
        final chords = service.practiceChords(nivelMax: 1, guitar: true);
        expect(chords.contains(Chord.named('Bb', 'minor')), isFalse);
      });

      test('subir el dial suma acordes, nunca quita', () {
        final n1 = service.practiceChords(nivelMax: 1, guitar: true);
        final n2 = service.practiceChords(nivelMax: 2, guitar: true);
        final n6 = service.practiceChords(
            nivelMax: ChordService.nivelesDificultad, guitar: true);
        expect(n2.length, greaterThan(n1.length));
        expect(n6.length, greaterThanOrEqualTo(n2.length));
        // Es cumulativo: lo de un tope bajo está también en uno más alto.
        for (final c in n1) {
          expect(n2.contains(c), isTrue);
        }
      });

      test('onlyBarre devuelve únicamente acordes con alguna cejilla', () {
        final conCejilla = service.practiceChords(
          nivelMax: ChordService.nivelesDificultad,
          guitar: true,
          onlyBarre: true,
        );
        expect(conCejilla, isNotEmpty);
        for (final c in conCejilla) {
          expect(service.resolve(c).guitarVoicings.any((v) => v.hasBarre),
              isTrue,
              reason: '${c.name} debería tener una posición con cejilla');
        }
      });

      test('piano devuelve acordes con posiciones de piano', () {
        final chords = service.practiceChords(nivelMax: 2, guitar: false);
        expect(chords, isNotEmpty);
        for (final c in chords) {
          expect(service.resolve(c).pianoVoicings, isNotEmpty);
        }
      });
    });
  });
}
