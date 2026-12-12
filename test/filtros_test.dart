import 'dart:math' as math;

import 'package:acordia/audio/filtros.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const fs = 16000.0;

  test('El filtro de guitarra elimina una señal continua (el retumbe)', () {
    final f = FiltroGuitarra(fs);
    double ultima = 0;
    for (var i = 0; i < 2000; i++) {
      ultima = f.procesar(1.0); // entrada constante = frecuencia 0
    }
    expect(ultima.abs(), lessThan(0.01));
  });

  test('El filtro deja pasar un tono dentro de la banda de la guitarra', () {
    final f = FiltroGuitarra(fs);
    const freq = 196.0; // sol de la 3ª cuerda, bien dentro de la banda
    double pico = 0;
    for (var i = 0; i < 4000; i++) {
      final x = math.sin(2 * math.pi * freq * i / fs);
      final y = f.procesar(x);
      if (i > 2000) pico = math.max(pico, y.abs()); // ya asentado
    }
    expect(pico, greaterThan(0.5)); // conserva buena parte de la amplitud
  });

  test('El filtro atenúa fuerte un tono agudo fuera de banda (siseo)', () {
    final f = FiltroGuitarra(fs);
    const freq = 5000.0; // muy por encima del corte de 1 kHz
    double pico = 0;
    for (var i = 0; i < 4000; i++) {
      final x = math.sin(2 * math.pi * freq * i / fs);
      final y = f.procesar(x);
      if (i > 2000) pico = math.max(pico, y.abs());
    }
    expect(pico, lessThan(0.2));
  });
}
