/// Banco de pruebas de detección: mide los 49 acordes del repertorio contra su
/// propia plantilla y contra la de todos los demás, con audio sintético.
///
/// Sirve para dos cosas:
/// 1. Diagnóstico: ver qué acordes se detectan mal y con cuál se confunden, sin
///    tener que tocarlos a mano uno por uno.
/// 2. Regresión: si un cambio en el cromagrama o en el validador empeora algún
///    acorde, el test lo canta.
///
/// Aviso honesto: el sintetizador es un **modelo** (ver `sintetizador_guitarra`).
/// Sus números absolutos son más optimistas que el micro real; lo que vale es la
/// comparación **relativa** entre configuraciones y, sobre todo, qué acordes
/// pierden contra un rival.
import 'package:acordia/audio/cromagrama.dart';
import 'package:acordia/audio/validador_acorde.dart';
import 'package:acordia/services/repertorio_juego.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sintetizador_guitarra.dart';

const int _fs = 16000;
const int _n = 4096;

class Medida {
  Medida(this.nombre, this.propio, this.rival, this.nombreRival);
  final String nombre;
  final double propio;
  final double rival;
  final String nombreRival;
  double get margen => propio - rival;
}

Map<String, List<double>> audioDe({required double fugaMuda}) {
  final sinte = SintetizadorGuitarra(sampleRate: _fs);
  return {
    for (final a in repertorioJuego)
      a.nombre: sinte.tocar(a.forma, muestras: _n, fugaMuda: fugaMuda),
  };
}

Map<String, List<double>> plantillasDe() => {
      for (final a in repertorioJuego)
        a.nombre: plantillaArmonica(a.forma.aVoicing().midi),
    };

List<Medida> medir(Map<String, List<double>> audio, Cromagrama crom) {
  const v = ValidadorAcorde();
  final plantillas = plantillasDe();
  final out = <Medida>[];
  for (final a in repertorioJuego) {
    final croma = crom.calcular(audio[a.nombre]!);
    if (croma == null) {
      out.add(Medida(a.nombre, 0, 1, '-'));
      continue;
    }
    final propio = v.evaluar(croma, plantillas[a.nombre]!).parecido;
    var mejor = 0.0;
    var quien = '-';
    for (final otro in repertorioJuego) {
      if (otro.nombre == a.nombre) continue;
      final p = v.evaluar(croma, plantillas[otro.nombre]!).parecido;
      if (p > mejor) {
        mejor = p;
        quien = otro.nombre;
      }
    }
    out.add(Medida(a.nombre, propio, mejor, quien));
  }
  return out;
}

void main() {
  final crom = Cromagrama(sampleRate: _fs, tamano: _n);
  final limpio = audioDe(fugaMuda: 0.0);
  final conFuga = audioDe(fugaMuda: 0.25);

  test('informe: los más flojos y los pares que se confunden', () {
    for (final caso in [('mute perfecto', limpio), ('fuga 0.25', conFuga)]) {
      final m = medir(caso.$2, crom);
      final porMargen = [...m]..sort((a, b) => a.margen.compareTo(b.margen));
      // ignore: avoid_print
      print('\n=== ${caso.$1} ===');
      for (final x in porMargen.take(10)) {
        // ignore: avoid_print
        print('${x.nombre.padRight(8)} propio=${x.propio.toStringAsFixed(3)}'
            '  rival=${x.rival.toStringAsFixed(3)} (${x.nombreRival})'
            '  margen=${x.margen.toStringAsFixed(3)}');
      }
    }

    // Los pares que de verdad duelen al jugar: comparten casi todas las cuerdas.
    const v = ValidadorAcorde();
    final plantillas = plantillasDe();
    const pares = [
      ('A', 'Am'),
      ('E', 'Em'),
      ('D', 'Dm'),
      ('C', 'Cmaj7'),
      ('G', 'G7'),
      ('A', 'A7'),
      ('D', 'D5'),
      ('E', 'E5'),
    ];
    // ignore: avoid_print
    print('\n=== tocando X, cuánto puntúa la plantilla de Y ===');
    for (final (x, y) in pares) {
      final croma = crom.calcular(conFuga[x]!);
      if (croma == null) continue;
      final propio = v.evaluar(croma, plantillas[x]!).parecido;
      final cruzado = v.evaluar(croma, plantillas[y]!).parecido;
      // ignore: avoid_print
      print('toco $x: $x=${propio.toStringAsFixed(3)}  '
          '$y=${cruzado.toStringAsFixed(3)}  '
          'margen=${(propio - cruzado).toStringAsFixed(3)}');
    }
  });

  test('cada acorde tocado se da por bueno contra todo el repertorio', () {
    const v = ValidadorAcorde();
    final plantillas = plantillasDe();
    for (final a in repertorioJuego) {
      final croma = crom.calcular(conFuga[a.nombre]!)!;
      final rivales = [
        for (final o in repertorioJuego)
          if (o.nombre != a.nombre) plantillas[o.nombre]!,
      ];
      final r = v.evaluar(croma, plantillas[a.nombre]!, rivales: rivales);
      expect(r.coincide, isTrue, reason: '${a.nombre} no se da por bueno');
    }
  });

  test('tocando un acorde no cuela su pariente cercano', () {
    const v = ValidadorAcorde();
    final plantillas = plantillasDe();
    // (lo que suena, lo que el juego pide): el fallo que se veía jugando.
    const trampas = [
      ('A', 'Am'),
      ('Am', 'A'),
      ('E', 'Em'),
      ('D', 'Dm'),
      ('G', 'G7'),
      ('C', 'Cmaj7'),
      ('D', 'D5'),
    ];
    for (final (suena, pedido) in trampas) {
      final croma = crom.calcular(conFuga[suena]!)!;
      final rivales = [
        for (final o in repertorioJuego)
          if (o.nombre != pedido) plantillas[o.nombre]!,
      ];
      final r = v.evaluar(croma, plantillas[pedido]!, rivales: rivales);
      expect(
        r.coincide,
        isFalse,
        reason: 'sonando $suena se da por bueno $pedido '
            '(${r.parecido.toStringAsFixed(3)})',
      );
    }
  });

  test('ningún acorde del repertorio pierde contra otro', () {
    for (final caso in [limpio, conFuga]) {
      for (final x in medir(caso, crom)) {
        expect(
          x.margen,
          greaterThan(0),
          reason: '${x.nombre} puntúa menos que ${x.nombreRival}',
        );
      }
    }
  });
}
