import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/services/chord_library.dart';
import 'package:acordia/services/chord_service.dart';
import 'package:acordia/services/repertorio_juego.dart';

void main() {
  late ChordService service;

  setUpAll(() {
    final g = File('assets/chords/guitar.json').readAsStringSync();
    final p = File('assets/chords/piano.json').readAsStringSync();
    service = ChordService(ChordLibrary.parse(guitarJson: g, pianoJson: p));
  });

  group('Pool del modo juego (guitarra = repertorio curado)', () {
    test('el tope 6 trae exactamente el repertorio curado', () {
      final cartas = service.cartasJuego(nivelMax: 6, guitar: true);
      expect(cartas.length, repertorioJuego.length);
    });

    test('el dial es cumulativo y arranca pequeño', () {
      final n1 = service.conteoJuego(nivelMax: 1, guitar: true);
      final n2 = service.conteoJuego(nivelMax: 2, guitar: true);
      expect(n1, acordesDeNivel(1).length);
      expect(n2, greaterThan(n1));
    });

    test('cada carta muestra su forma curada, sin muteos interiores', () {
      final cartas = service.cartasJuego(nivelMax: 6, guitar: true);
      for (final c in cartas) {
        final v = c.resolved.guitarVoicings.single;
        final primero = v.frets.indexWhere((f) => f >= 0);
        final ultimo = v.frets.lastIndexWhere((f) => f >= 0);
        for (var i = primero; i <= ultimo; i++) {
          expect(v.frets[i] >= 0, isTrue,
              reason: '${c.nombre}: la forma mostrada mutea por dentro');
        }
      }
    });

    test('la quinta se valida como 2 notas, no como tríada', () {
      final cartas = service.cartasJuego(nivelMax: 4, guitar: true);
      final e5 = cartas.firstWhere((c) => c.nombre == 'E5');
      expect(e5.notasObjetivo.toSet().length, 2);
    });

    test('onlyBarre deja solo cejillas', () {
      final cartas =
          service.cartasJuego(nivelMax: 6, guitar: true, onlyBarre: true);
      expect(cartas, isNotEmpty);
      for (final c in cartas) {
        expect(c.tieneCejilla, isTrue);
      }
    });
  });
}
