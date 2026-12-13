/// Cromagrama: la "huella" de qué notas suenan en un trozo de audio, sin
/// importar la octava.
///
/// Es la base de la validación de acordes (Árbol 10). Un acorde es polifónico
/// —varias notas a la vez— y el detector monofónico del afinador no sirve. En
/// lugar de separar las notas (poco fiable), medimos cuánta energía cae en cada
/// una de las 12 clases de altura (do, do♯, …) sumando todas las octavas. Eso
/// es el cromagrama, y se compara luego con el acorde que hemos pedido
/// (ver [ValidadorAcorde]).
///
/// Método estándar en recuperación de información musical (MIR): ventana de
/// Hann → FFT → espectro de potencia → se pliega a 12 casillas por la clase de
/// altura más cercana de cada frecuencia. Dart puro salvo la FFT, que la pone
/// el paquete `fftea` (no se reinventa la rueda).
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:fftea/fftea.dart';

double _log2(double x) => log(x) / ln2;

/// Cómo se pesa la energía de cada bin antes de plegarla a las 12 casillas.
enum CompresionEspectro {
  /// Magnitud al cuadrado. La nota más fuerte manda con diferencia.
  potencia,

  /// Magnitud a secas: el reparto es más plano.
  magnitud,

  /// `log(1 + γ·magnitud)`: lo estándar en MIR. Aplana el rango dinámico, así
  /// el cromagrama dice **qué notas hay** en vez de **cuál suena más fuerte**.
  logaritmica,
}

class Cromagrama {
  Cromagrama({
    required this.sampleRate,
    this.tamano = 4096,
    this.freqMin = 70,
    this.freqMax = 1600,
    this.compresion = CompresionEspectro.magnitud,
    this.gamma = 200,
  }) : _fft = FFT(tamano) {
    // Ventana de Hann, para que la fuga espectral no ensucie las casillas.
    _hann = Float64List(tamano);
    for (var i = 0; i < tamano; i++) {
      _hann[i] = 0.5 - 0.5 * cos(2 * pi * i / (tamano - 1));
    }
    // A qué clase de altura (0-11) pertenece cada bin de la FFT, o -1 si cae
    // fuera de la banda útil. Se calcula una sola vez.
    final nBins = tamano ~/ 2 + 1;
    _claseDeBin = Int8List(nBins);
    for (var k = 0; k < nBins; k++) {
      final f = k * sampleRate / tamano;
      if (k == 0 || f < freqMin || f > freqMax) {
        _claseDeBin[k] = -1;
        continue;
      }
      final midi = 69 + 12 * _log2(f / 440);
      _claseDeBin[k] = (midi.round() % 12 + 12) % 12;
    }
  }

  /// Frecuencia de muestreo del audio de entrada (Hz).
  final int sampleRate;

  /// Tamaño de la ventana de análisis en muestras (potencia de 2). 4096 a
  /// 16 kHz ≈ 256 ms: resolución suficiente para separar semitonos en los
  /// graves de la guitarra.
  final int tamano;

  /// Banda de frecuencias que se tiene en cuenta (fundamentales y primeros
  /// armónicos de la guitarra; se descarta el retumbe y lo muy agudo).
  final double freqMin;
  final double freqMax;

  /// Cómo se pesa cada bin (ver [CompresionEspectro]).
  final CompresionEspectro compresion;

  /// Factor de la compresión logarítmica. Cuanto más alto, más se realzan los
  /// parciales flojos frente al más fuerte.
  final double gamma;

  final FFT _fft;
  late final Float64List _hann;
  late final Int8List _claseDeBin;

  /// Cromagrama de una ventana de audio: 12 valores (clase 0 = C) normalizados
  /// a suma 1. Devuelve `null` si no hay energía en la banda útil (silencio).
  ///
  /// Usa las últimas [tamano] muestras de [muestras]; si hay menos, rellena con
  /// ceros.
  List<double>? calcular(List<double> muestras) {
    final x = Float64List(tamano);
    final desde = muestras.length > tamano ? muestras.length - tamano : 0;
    final n = muestras.length - desde;
    for (var i = 0; i < n; i++) {
      x[i] = muestras[desde + i] * _hann[i];
    }

    final mags = _fft.realFft(x).discardConjugates().magnitudes();
    // Escala común para que gamma signifique lo mismo con cualquier volumen.
    var pico = 0.0;
    if (compresion == CompresionEspectro.logaritmica) {
      for (var k = 0; k < mags.length; k++) {
        if (_claseDeBin[k] >= 0 && mags[k] > pico) pico = mags[k];
      }
    }

    final chroma = List<double>.filled(12, 0);
    var total = 0.0;
    for (var k = 0; k < mags.length; k++) {
      final pc = _claseDeBin[k];
      if (pc < 0) continue;
      final m = mags[k];
      final peso = switch (compresion) {
        CompresionEspectro.potencia => m * m,
        CompresionEspectro.magnitud => m,
        CompresionEspectro.logaritmica =>
          pico <= 0 ? 0.0 : log(1 + gamma * (m / pico)),
      };
      chroma[pc] += peso;
      total += peso;
    }
    if (total <= 0) return null;
    for (var i = 0; i < 12; i++) {
      chroma[i] /= total;
    }
    return chroma;
  }
}
