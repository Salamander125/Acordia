/// `Juez` (Árbol 5): si la respuesta vale y con qué calidad.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/services/juez.dart';

void main() {
  const juez = Juez();

  test('un acierto siempre cuenta como acertado', () {
    for (final ms in [0, 500, 1500, 3000, 8000, 20000]) {
      expect(juez.juzgar(Duration(milliseconds: ms)).acertado, isTrue,
          reason: '$ms ms');
    }
  });

  test('la calidad baja por tramos según lo que se ha tardado', () {
    expect(juez.juzgar(const Duration(milliseconds: 500)).calidad, 1.0);
    expect(juez.juzgar(const Duration(milliseconds: 2000)).calidad, 0.78);
    expect(juez.juzgar(const Duration(milliseconds: 5000)).calidad, 0.52);
    expect(juez.juzgar(const Duration(milliseconds: 10000)).calidad, 0.32);
  });

  test('la calidad nunca sube al tardar más (monotonía, fuzz)', () {
    var anterior = juez.juzgar(Duration.zero).calidad;
    for (var ms = 0; ms <= 20000; ms += 137) {
      final actual = juez.juzgar(Duration(milliseconds: ms)).calidad;
      expect(actual, lessThanOrEqualTo(anterior), reason: 'ms=$ms');
      anterior = actual;
    }
  });

  test('agotado nunca es un acierto', () {
    expect(Veredicto.agotado.acertado, isFalse);
  });
}
