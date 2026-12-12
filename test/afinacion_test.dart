import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/models/afinacion.dart';

void main() {
  test('La referencia La4 = 440 Hz es MIDI 69', () {
    expect(hzDeMidi(69), closeTo(440, 0.001));
    expect(nombreDeMidi(69), 'A');
    expect(midiDeHz(440), closeTo(69, 0.001));
  });

  test('La afinación estándar son las notas correctas, sin octava', () {
    final estandar = afinacionesGuitarra.first;
    expect(estandar.nombre, 'Estándar');
    expect(estandar.cuerdas.map(nombreDeMidi).toList(),
        ['E', 'A', 'D', 'G', 'B', 'E']);
  });

  test('El afinado dirigido elige la cuerda correcta por su altura', () {
    final estandar = afinacionesGuitarra.first;

    // Mi grave justo (82.41 Hz): 6ª cuerda (índice 0), afinada.
    final grave = estandar.cuerdaMasCercana(hzDeMidi(40));
    expect(grave.cuerda, 0);
    expect(grave.cents, closeTo(0, 0.5));

    // Mi agudo (329.63 Hz): 1ª cuerda (índice 5), no la 6ª, pese a ser "mi".
    final agudo = estandar.cuerdaMasCercana(hzDeMidi(64));
    expect(agudo.cuerda, 5);

    // Un pelo por debajo del mi grave: la misma cuerda, pero grave (cents < 0).
    final flojo = estandar.cuerdaMasCercana(hzDeMidi(40) * 0.99);
    expect(flojo.cuerda, 0);
    expect(flojo.cents, lessThan(0));
  });

  test('Transponer medio tono abajo baja cada cuerda un semitono', () {
    final estandar = afinacionesGuitarra.first;
    final medioAbajo = estandar.transportar(-1);
    for (var i = 0; i < estandar.cuerdas.length; i++) {
      expect(medioAbajo.cuerdas[i], estandar.cuerdas[i] - 1);
    }
    // Estándar −1 = mi bemol en cada cuerda.
    expect(medioAbajo.cuerdas.first, 39);
    expect(nombreDeMidi(medioAbajo.cuerdas.first), 'D♯'); // = Mi♭
  });

  test('etiquetaOffset describe tonos y medios tonos', () {
    expect(etiquetaOffset(0), 'original');
    expect(etiquetaOffset(-1), 'medio abajo');
    expect(etiquetaOffset(-2), '1 tono abajo');
    expect(etiquetaOffset(-3), '1 tono y medio abajo');
    expect(etiquetaOffset(2), '1 tono arriba');
  });
}
