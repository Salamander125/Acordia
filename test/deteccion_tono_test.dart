import 'dart:math' as math;

import 'package:acordia/audio/deteccion_tono.dart';
import 'package:flutter_test/flutter_test.dart';

const fs = 16000.0;

List<double> _tono(double hz, int n, {List<double> armonicos = const [1.0]}) {
  return [
    for (var i = 0; i < n; i++)
      () {
        double s = 0;
        for (var k = 0; k < armonicos.length; k++) {
          s += armonicos[k] * math.sin(2 * math.pi * hz * (k + 1) * i / fs);
        }
        return s;
      }(),
  ];
}

void main() {
  final det = DetectorTono(sampleRate: fs);

  test('Detecta un tono limpio con precisión', () {
    final r = det.detectar(_tono(196, 3072)); // sol de la 3ª cuerda
    expect(r, isNotNull);
    expect(r!.hz, closeTo(196, 1));
    expect(r.claridad, greaterThan(0.9));
  });

  test('No baja de octava en una grave con 2º armónico más fuerte', () {
    // Mi grave (82.41 Hz) con el 2º armónico MÁS fuerte que el fundamental:
    // el caso que hacía fallar a YIN.
    final r = det.detectar(_tono(82.41, 3072, armonicos: [0.5, 1.0, 0.4]));
    expect(r, isNotNull);
    expect(r!.hz, closeTo(82.41, 2)); // ~82, no ~165
  });

  test('El ruido da claridad baja', () {
    final rnd = math.Random(1);
    final ruido = [for (var i = 0; i < 3072; i++) rnd.nextDouble() * 2 - 1];
    final r = det.detectar(ruido);
    // O no detecta nada, o lo hace con poca confianza.
    expect(r == null || r.claridad < 0.8, isTrue);
  });
}
