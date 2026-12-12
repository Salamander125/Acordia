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

  group('ValidadorAcorde (puro)', () {
    const v = ValidadorAcorde();
    final doMayor = List<double>.filled(12, 0);
    doMayor[0] = doMayor[4] = doMayor[7] = 1 / 3; // C, E, G

    test('acepta el acorde cuyas notas suenan', () {
      expect(v.evaluar(doMayor, [0, 4, 7]).coincide, isTrue);
    });

    test('rechaza un acorde al que le falta una nota', () {
      // La menor = A, C, E (9, 0, 4): comparte C y E, pero no suena el La.
      final r = v.evaluar(doMayor, [9, 0, 4]);
      expect(r.coincide, isFalse);
      expect(r.peorNota, lessThan(v.umbralNota));
    });

    test('sin notas objetivo no coincide', () {
      expect(v.evaluar(doMayor, const <int>[]).coincide, isFalse);
    });
  });

  group('Cromagrama + Validador + modelo (integración)', () {
    final crom = Cromagrama(sampleRate: fs, tamano: n);
    const v = ValidadorAcorde();
    final c = crom.calcular(_tono([261.63, 329.63, 392.00], n, fs))!;

    test('un Do mayor tocado valida contra C mayor del modelo', () {
      expect(
        v.evaluar(c, Chord.named('C', 'major').notePitchClasses).coincide,
        isTrue,
      );
    });

    test('ese mismo Do mayor no valida como La menor', () {
      expect(
        v.evaluar(c, Chord.named('A', 'minor').notePitchClasses).coincide,
        isFalse,
      );
    });
  });
}
