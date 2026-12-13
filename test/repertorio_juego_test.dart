import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/services/repertorio_juego.dart';

void main() {
  group('Repertorio de juego: cada forma suena a lo que dice', () {
    for (final a in repertorioJuego) {
      final etiqueta = a.forma.etiqueta == null ? '' : ' (${a.forma.etiqueta})';
      test('${a.nombre}$etiqueta nivel ${a.nivel}', () {
        final sonadas = a.forma.notasSonadas();

        // 1) Ninguna nota ajena al acorde.
        for (final n in sonadas) {
          expect(a.notasEsperadas.contains(n), isTrue,
              reason: '${a.nombre}: suena una nota ($n) que no es del acorde '
                  '(${a.notasEsperadas}). Trastes: ${a.forma.trastes}');
        }

        // 2) Todas las notas imprescindibles presentes (la 5ª puede faltar).
        for (final n in a.notasEsenciales) {
          expect(sonadas.contains(n), isTrue,
              reason: '${a.nombre}: falta una nota esencial ($n). '
                  'Suenan: $sonadas. Trastes: ${a.forma.trastes}');
        }

        // 3) La fundamental tiene que sonar.
        expect(sonadas.contains(a.raiz), isTrue,
            reason: '${a.nombre}: no suena la fundamental (${a.raiz}).');

        // 4) Al menos dos cuerdas suenan (nada de "formas" de una nota).
        final cuerdas = a.forma.trastes.where((f) => f >= 0).length;
        expect(cuerdas, greaterThanOrEqualTo(2),
            reason: '${a.nombre}: solo suena $cuerdas cuerda(s).');

        // 5) Sin muteos interiores: no se silencia una cuerda entre dos que
        //    suenan (lo que hacía rara la basura del dataset).
        final frets = a.forma.trastes;
        final primero = frets.indexWhere((f) => f >= 0);
        final ultimo = frets.lastIndexWhere((f) => f >= 0);
        for (var i = primero; i <= ultimo; i++) {
          expect(frets[i] >= 0, isTrue,
              reason: '${a.nombre}: mutea una cuerda interior. '
                  'Trastes: $frets');
        }
      });
    }

    test('el voicing calculado conserva las mismas notas', () {
      for (final a in repertorioJuego) {
        final delVoicing = a.forma.aVoicing().midi.map((m) => m % 12).toSet();
        expect(delVoicing, a.forma.notasSonadas(),
            reason: '${a.nombre}: el voicing calculado no cuadra.');
      }
    });
  });

  group('Estructura del repertorio', () {
    test('cubre los 6 niveles del dial', () {
      for (var n = 1; n <= nivelesJuego; n++) {
        expect(acordesDeNivel(n), isNotEmpty, reason: 'Nivel $n vacío');
      }
    });

    test('el dial es cumulativo: subir suma, nunca quita', () {
      var previo = 0;
      for (var n = 1; n <= nivelesJuego; n++) {
        final hasta = acordesHasta(n).length;
        expect(hasta, greaterThan(previo),
            reason: 'El nivel $n no añade acordes');
        previo = hasta;
      }
      expect(acordesHasta(nivelesJuego).length, repertorioJuego.length);
    });

    test('toda calidad usada está definida', () {
      for (final a in repertorioJuego) {
        expect(intervalosCalidad.containsKey(a.calidad), isTrue,
            reason: 'Calidad sin definir: ${a.calidad}');
        expect(esencialesCalidad.containsKey(a.calidad), isTrue);
      }
    });
  });
}
