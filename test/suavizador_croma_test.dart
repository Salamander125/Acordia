import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/audio/suavizador_croma.dart';

/// Un cromagrama de 12 clases con un valor fijo en todas.
List<double> _plano(double v) => List<double>.filled(12, v);

void main() {
  group('SuavizadorCroma', () {
    test('la primera ventana sale tal cual', () {
      final s = SuavizadorCroma();
      final c = _plano(0.5);
      expect(s.suavizar(c), equals(c));
      expect(s.acumuladas, 1);
    });

    test('promedia las últimas ventanas', () {
      final s = SuavizadorCroma(ventanas: 3);
      s.suavizar(_plano(0.0));
      s.suavizar(_plano(0.3));
      final media = s.suavizar(_plano(0.6));
      // (0.0 + 0.3 + 0.6) / 3 = 0.3
      expect(media[0], closeTo(0.3, 1e-9));
    });

    test('no mira más atrás de las ventanas pedidas', () {
      final s = SuavizadorCroma(ventanas: 2);
      s.suavizar(_plano(1.0)); // esta debe quedar fuera al final
      s.suavizar(_plano(0.0));
      final media = s.suavizar(_plano(0.0));
      expect(media[0], closeTo(0.0, 1e-9));
      expect(s.acumuladas, 2);
    });

    test('un pico de ruido en una ventana queda rebajado', () {
      final s = SuavizadorCroma(ventanas: 3);
      s.suavizar(_plano(0.1));
      s.suavizar(_plano(0.1));
      final media = s.suavizar(_plano(0.7)); // fotograma sucio
      // El pico no manda: (0.1 + 0.1 + 0.7) / 3 = 0.3
      expect(media[0], closeTo(0.3, 1e-9));
      expect(media[0], lessThan(0.7));
    });

    test('reiniciar impide que el acorde anterior se mezcle', () {
      final s = SuavizadorCroma(ventanas: 3);
      s.suavizar(_plano(0.9));
      s.suavizar(_plano(0.9));
      s.reiniciar();
      expect(s.acumuladas, 0);
      final c = _plano(0.2);
      expect(s.suavizar(c), equals(c)); // empieza de cero
    });
  });
}
