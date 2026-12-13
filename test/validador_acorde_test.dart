import 'dart:math';

import 'package:acordia/audio/cromagrama.dart';
import 'package:acordia/audio/validador_acorde.dart';
import 'package:acordia/models/chord.dart';
import 'package:flutter_test/flutter_test.dart';

/// Una señal de [n] muestras con la suma de varias frecuencias (senos puros).
List<double> _tono(List<double> freqs, int n, int fs) {
  final x = List<double>.filled(n, 0);
  for (var i = 0; i < n; i++) {
    var s = 0.0;
    for (final f in freqs) {
      s += sin(2 * pi * f * i / fs);
    }
    x[i] = s / freqs.length;
  }
  return x;
}

void main() {
  const fs = 16000;
  const n = 4096;

  group('Cromagrama', () {
    final crom = Cromagrama(sampleRate: fs, tamano: n);

    test('un Do mayor (C4+E4+G4) concentra la energía en C, E y G', () {
      final c = crom.calcular(_tono([261.63, 329.63, 392.00], n, fs))!;
      // C = 0, E = 4, G = 7.
      final enFoco = c[0] + c[4] + c[7];
      expect(enFoco, greaterThan(0.9));
      // Y son las tres clases con más energía.
      for (var pc = 0; pc < 12; pc++) {
        if (pc == 0 || pc == 4 || pc == 7) continue;
        expect(c[pc], lessThan(c[0]));
        expect(c[pc], lessThan(c[4]));
        expect(c[pc], lessThan(c[7]));
      }
    });

    test('el silencio no da cromagrama', () {
      expect(crom.calcular(List<double>.filled(n, 0)), isNull);
    });
  });

  group('ValidadorAcorde (parecido por coseno)', () {
    const v = ValidadorAcorde();
    final doMayor = List<double>.filled(12, 0);
    doMayor[0] = doMayor[4] = doMayor[7] = 1 / 3; // C, E, G

    test('acepta el acorde cuya plantilla coincide', () {
      expect(v.evaluar(doMayor, plantillaDeClases([0, 4, 7])).coincide, isTrue);
    });

    test('con rivales, gana el acorde que de verdad suena', () {
      // Tocando Do mayor, pedimos La menor (comparte Do y Mi). Aunque su
      // parecido sea alto, el propio Do mayor puntúa más: no cuela.
      final r = v.evaluar(
        doMayor,
        plantillaDeClases([9, 0, 4]), // La menor
        rivales: [plantillaDeClases([0, 4, 7])], // Do mayor
        nombresRivales: const ['C'],
      );
      expect(r.coincide, isFalse);
      expect(r.mejorRival, greaterThan(r.parecido));
      expect(r.quienRival, 'C');
    });

    test('el acorde correcto sí pasa aunque haya rivales', () {
      final r = v.evaluar(
        doMayor,
        plantillaDeClases([0, 4, 7]), // Do mayor
        rivales: [plantillaDeClases([9, 0, 4])], // La menor
      );
      expect(r.coincide, isTrue);
      expect(r.parecido, greaterThan(r.mejorRival));
    });

    test('plantilla vacía no coincide', () {
      expect(v.evaluar(doMayor, plantillaDeClases(const [])).coincide, isFalse);
    });
  });

  group('plantillaArmonica modela los sobretonos', () {
    test('una quinta pone energía en la quinta por el 3er armónico', () {
      // Solo la fundamental Do (MIDI 48): su 3er armónico cae en Sol.
      final t = plantillaArmonica([48]);
      expect(t[0], greaterThan(0)); // Do (fundamental)
      expect(t[7], greaterThan(0)); // Sol (quinta, del 3er armónico)
      expect(t[7], lessThan(t[0])); // pero menos que la fundamental
    });
  });

  group('Cromagrama + Validador + modelo (integración)', () {
    final crom = Cromagrama(sampleRate: fs, tamano: n);
    const v = ValidadorAcorde();
    final c = crom.calcular(_tono([261.63, 329.63, 392.00], n, fs))!;

    test('un Do mayor tocado valida contra la plantilla de C mayor', () {
      final t = plantillaDeClases(Chord.named('C', 'major').notePitchClasses);
      expect(v.evaluar(c, t).coincide, isTrue);
    });

    test('ese mismo Do mayor no valida como La menor', () {
      final t = plantillaDeClases(Chord.named('A', 'minor').notePitchClasses);
      expect(v.evaluar(c, t).coincide, isFalse);
    });
  });
}
