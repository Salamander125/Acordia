import 'dart:math' as math;

/// Un filtro biquad (segundo orden), la pieza estándar para quitar graves o
/// agudos de una señal de audio muestra a muestra. Coeficientes del recetario
/// de Robert Bristow-Johnson. Guarda estado entre muestras, así que hay uno por
/// flujo de audio y se reinicia al empezar a grabar.
class Biquad {
  Biquad._(this._b0, this._b1, this._b2, this._a1, this._a2);

  final double _b0, _b1, _b2, _a1, _a2;
  double _x1 = 0, _x2 = 0, _y1 = 0, _y2 = 0;

  /// Paso bajo: deja pasar lo que esté por debajo de [corte] Hz.
  factory Biquad.pasoBajo(double fs, double corte, {double q = 0.707}) {
    final w0 = 2 * math.pi * corte / fs;
    final cosw = math.cos(w0);
    final alpha = math.sin(w0) / (2 * q);
    final b1 = 1 - cosw;
    final b0 = b1 / 2;
    return Biquad._normalizar(b0, b1, b0, 1 + alpha, -2 * cosw, 1 - alpha);
  }

  /// Paso alto: deja pasar lo que esté por encima de [corte] Hz.
  factory Biquad.pasoAlto(double fs, double corte, {double q = 0.707}) {
    final w0 = 2 * math.pi * corte / fs;
    final cosw = math.cos(w0);
    final alpha = math.sin(w0) / (2 * q);
    final b1 = -(1 + cosw);
    final b0 = (1 + cosw) / 2;
    return Biquad._normalizar(b0, b1, b0, 1 + alpha, -2 * cosw, 1 - alpha);
  }

  factory Biquad._normalizar(
      double b0, double b1, double b2, double a0, double a1, double a2) {
    return Biquad._(b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0);
  }

  double procesar(double x) {
    final y = _b0 * x + _b1 * _x1 + _b2 * _x2 - _a1 * _y1 - _a2 * _y2;
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    _y1 = y;
    return y;
  }

  void reiniciar() => _x1 = _x2 = _y1 = _y2 = 0;
}

/// Cadena de filtros centrada en la banda de la guitarra: quita el retumbe por
/// debajo de ~70 Hz y el siseo/voces agudas por encima de ~1 kHz, que es de
/// donde viene la mayor parte del ruido de fondo. Lo que queda es, sobre todo,
/// la guitarra, así que el detector de tono se lía mucho menos.
class FiltroGuitarra {
  FiltroGuitarra(double fs)
      : _hp = Biquad.pasoAlto(fs, 70),
        _lp = Biquad.pasoBajo(fs, 1000);

  final Biquad _hp;
  final Biquad _lp;

  double procesar(double x) => _lp.procesar(_hp.procesar(x));

  void reiniciar() {
    _hp.reiniciar();
    _lp.reiniciar();
  }
}
