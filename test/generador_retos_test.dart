/// `GeneradorDeRetos` (Árbol 5): de dónde sale cada reto y en qué orden.
library;

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/services/chord_library.dart';
import 'package:acordia/services/chord_service.dart';
import 'package:acordia/services/generador_retos.dart';

void main() {
  late ChordService service;

  setUpAll(() {
    final g = File('assets/chords/guitar.json').readAsStringSync();
    final p = File('assets/chords/piano.json').readAsStringSync();
    service = ChordService(ChordLibrary.parse(guitarJson: g, pianoJson: p));
  });

  late List<CartaJuego> cartas;
  setUpAll(() {
    cartas = service.cartasJuego(nivelMax: 6, guitar: true);
  });

  test('primero() siempre da un reto del repertorio', () {
    final gen = GeneradorDeRetos(List.of(cartas), aleatorio: Random(1));
    final reto = gen.primero();
    expect(gen.repertorio.contains(reto), isTrue);
  });

  test('siguiente() nunca repite el reto actual (fuzz)', () {
    for (var seed = 0; seed < 200; seed++) {
      final gen = GeneradorDeRetos(List.of(cartas), aleatorio: Random(seed));
      final actual = gen.primero();
      final next = gen.siguiente(actual);
      expect(next, isNot(same(actual)), reason: 'seed=$seed');
    }
  });

  test('con un solo reto en el repertorio, siguiente() devuelve el mismo', () {
    final gen = GeneradorDeRetos([cartas.first], aleatorio: Random(0));
    final actual = gen.primero();
    expect(gen.siguiente(actual), same(actual));
  });

  test('rivalesDe excluye las formas con el mismo nombre que el objetivo', () {
    final gen = GeneradorDeRetos(List.of(cartas), aleatorio: Random(2));
    final objetivo = gen.repertorio.first;
    final rivales = gen.rivalesDe(objetivo);
    // Ninguna plantilla rival debe ser la del propio objetivo (mismo nombre).
    final propias = gen.repertorio
        .where((c) => c.nombre == objetivo.nombre)
        .map((c) => c.plantilla);
    for (final p in propias) {
      expect(rivales.any((r) => identical(r, p)), isFalse);
    }
    expect(rivales.length, gen.repertorio.length - propias.length);
  });

  test('vacio refleja un repertorio vacío sin reventar', () {
    final gen = GeneradorDeRetos(<CartaJuego>[]);
    expect(gen.vacio, isTrue);
    expect(gen.longitud, 0);
  });
}
