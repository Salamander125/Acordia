/// Sintetizador de guitarra para el banco de pruebas de detección.
///
/// No entra en la app: es utillaje de test. Sirve para medir la detección de los
/// 49 acordes del repertorio **sin tener que tocarlos uno a uno**, y para probar
/// hipótesis concretas (¿y si la cuerda muda se escapa un poco?, ¿y si una
/// cuerda suena más fuerte que las otras?).
///
/// Modela cada cuerda como una suma de parciales (armónicos) con amplitud
/// decreciente, decaimiento más rápido cuanto más agudo es el parcial, y una
/// ganancia distinta por cuerda (las graves suenan más). Eso basta para que el
/// cromagrama se parezca a lo que ve el micro de verdad.
library;

import 'dart:math' as math;

import 'package:acordia/services/repertorio_juego.dart';

class SintetizadorGuitarra {
  SintetizadorGuitarra({this.sampleRate = 16000, this.armonicos = 12});

  final int sampleRate;
  final int armonicos;

  /// Cuánto suena cada cuerda al rasguear, de la 6ª a la 1ª. Las graves tienen
  /// más cuerpo; así el reparto de energía no sale irrealmente plano.
  static const List<double> gananciaCuerda = [1.0, 0.95, 0.9, 0.78, 0.68, 0.6];

  /// Genera la ventana de audio de una [forma] tocada.
  ///
  /// - [muestras]: largo de la ventana.
  /// - [tiempoInicio]: en qué momento de la nota cae la ventana (s). 0 = justo
  ///   al pulsar; valores mayores simulan el acorde ya sostenido.
  /// - [fugaMuda]: cuánto se escapa una cuerda que debería estar muda (0 = mute
  ///   perfecto, 0.2 = suena al 20%). Es lo que pasa de verdad al tocar.
  /// - [ruido]: ruido blanco de fondo, relativo al pico.
  /// - [semilla]: fases y pequeñas variaciones deterministas.
  List<double> tocar(
    FormaJuego forma, {
    int muestras = 4096,
    double tiempoInicio = 0.12,
    double fugaMuda = 0.0,
    double ruido = 0.0,
    int semilla = 7,
  }) {
    final rnd = math.Random(semilla);
    final x = List<double>.filled(muestras, 0);

    for (var cuerda = 0; cuerda < forma.trastes.length; cuerda++) {
      final traste = forma.trastes[cuerda];
      final muda = traste < 0;
      if (muda && fugaMuda <= 0) continue;

      // Una cuerda muda que se escapa suena al aire (es lo que hace el dedo que
      // no apaga del todo): por eso puede meter notas ajenas al acorde.
      final midi = afinacionEstandarMidi[cuerda] + (muda ? 0 : traste);
      final ganancia =
          gananciaCuerda[cuerda] * (muda ? fugaMuda : 1.0) *
              (0.85 + 0.3 * rnd.nextDouble());
      final f0 = 440 * math.pow(2, (midi - 69) / 12).toDouble();

      for (var h = 1; h <= armonicos; h++) {
        final f = f0 * h;
        if (f >= sampleRate / 2) break;
        final fase = rnd.nextDouble() * 2 * math.pi;
        // Amplitud del parcial y decaimiento: los agudos se apagan antes.
        final amp = ganancia / math.pow(h, 1.2);
        final tasa = 1.0 + 1.2 * h;
        for (var i = 0; i < muestras; i++) {
          final t = tiempoInicio + i / sampleRate;
          x[i] += amp * math.exp(-tasa * t) * math.sin(2 * math.pi * f * t + fase);
        }
      }
    }

    var pico = 0.0;
    for (final v in x) {
      final a = v.abs();
      if (a > pico) pico = a;
    }
    if (pico <= 0) return x;
    for (var i = 0; i < muestras; i++) {
      x[i] = x[i] / pico + (ruido > 0 ? (rnd.nextDouble() * 2 - 1) * ruido : 0);
    }
    return x;
  }
}
