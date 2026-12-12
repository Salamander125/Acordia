import 'dart:math' as math;

/// Lo que devuelve el detector: la frecuencia en Hz y la "claridad" (0..1), lo
/// nítida que es la periodicidad. Claridad baja = ruido o sonido dudoso.
class TonoDetectado {
  const TonoDetectado(this.hz, this.claridad);
  final double hz;
  final double claridad;
}

/// Detector de tono por el **método de McLeod (MPM)**, elegido tras investigar
/// por qué YIN nos bajaba octavas en las cuerdas graves.
///
/// El problema de YIN: al puntear una cuerda grave, su 2º armónico suele sonar
/// más que el fundamental, y la normalización acumulativa de YIN se engancha al
/// periodo doble → lectura una octava por debajo. MPM lo evita de dos maneras:
///  1. Normaliza por desfase (NSDF), no de forma acumulada, así el fundamental
///     se mantiene como el pico más alto.
///  2. En vez del pico más alto, coge el **primer** pico que alcanza
///     [umbralPico] (≈0.8) del máximo. Ese es el periodo fundamental; los
///     submúltiplos (octavas) quedan descartados.
///
/// Trabaja en el dominio del tiempo, lo correcto para notas graves: a 82 Hz la
/// FFT no distingue un semitono, pero medir el periodo sí.
class DetectorTono {
  DetectorTono({
    required this.sampleRate,
    this.umbralPico = 0.8,
    this.freqMin = 40,
    this.freqMax = 1200,
  });

  final double sampleRate;

  /// Fracción del pico máximo que debe alcanzar un pico para valer como
  /// fundamental. 0.8 es el punto dulce: más alto baja octavas, más bajo sube.
  final double umbralPico;
  final double freqMin;
  final double freqMax;

  TonoDetectado? detectar(List<double> x) {
    final n = x.length;
    final tauMax = math.min(n - 2, (sampleRate / freqMin).ceil());
    final tauMin = math.max(2, (sampleRate / freqMax).floor());
    if (tauMax <= tauMin + 2) return null;

    // NSDF: función de diferencia cuadrática normalizada (McLeod & Wyvill).
    final nsdf = List<double>.filled(tauMax + 1, 0);
    for (var tau = 0; tau <= tauMax; tau++) {
      double ac = 0; // autocorrelación a este desfase
      double m = 0; // energía de los dos tramos
      final lim = n - tau;
      for (var j = 0; j < lim; j++) {
        final a = x[j];
        final b = x[j + tau];
        ac += a * b;
        m += a * a + b * b;
      }
      nsdf[tau] = m > 0 ? 2 * ac / m : 0;
    }

    // Máximos de cada tramo positivo, saltando el lóbulo inicial (tau pequeño).
    final picos = <int>[];
    var tau = 1;
    while (tau < tauMax && nsdf[tau] > 0) {
      tau++;
    }
    while (tau < tauMax) {
      if (nsdf[tau] > 0) {
        var maxTau = tau;
        while (tau < tauMax && nsdf[tau] > 0) {
          if (nsdf[tau] > nsdf[maxTau]) maxTau = tau;
          tau++;
        }
        if (maxTau >= tauMin) picos.add(maxTau);
      } else {
        tau++;
      }
    }
    if (picos.isEmpty) return null;

    double maxVal = 0;
    for (final p in picos) {
      if (nsdf[p] > maxVal) maxVal = nsdf[p];
    }
    if (maxVal <= 0) return null;
    final corte = umbralPico * maxVal;

    // El primer pico que supere el corte: el fundamental, no un submúltiplo.
    var elegido = picos.first;
    for (final p in picos) {
      if (nsdf[p] >= corte) {
        elegido = p;
        break;
      }
    }

    // Interpolación parabólica para afinar el periodo entre muestras.
    final periodo = _interpolar(nsdf, elegido);
    if (periodo <= 0) return null;
    final hz = sampleRate / periodo;
    if (hz < freqMin || hz > freqMax) return null;
    return TonoDetectado(hz, nsdf[elegido].clamp(0.0, 1.0));
  }

  double _interpolar(List<double> y, int i) {
    if (i <= 0 || i >= y.length - 1) return i.toDouble();
    final a = y[i - 1];
    final b = y[i];
    final c = y[i + 1];
    final denom = a - 2 * b + c;
    if (denom == 0) return i.toDouble();
    return i + 0.5 * (a - c) / denom;
  }
}
