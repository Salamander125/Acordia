/// Portal de ataque: decide cuándo un sonido es un **rasgueo nuevo** y no la
/// cola del acorde anterior.
///
/// Problema que resuelve: al pasar de La a La menor (casi idénticos), la cuerda
/// que sigue sonando del acorde anterior bastaba para dar el nuevo por bueno sin
/// tocarlo. La solución es exigir un **ataque**: un repunte de volumen por
/// encima de la envolvente reciente. La cola de un acorde solo **decae**, nunca
/// repunta, así que no arma el portal; un rasgueo de verdad sí.
///
/// Es una pieza pura (sin audio ni interfaz): se le da el volumen (RMS) de cada
/// ventana y dice si ya hubo ataque desde el último acorde. Así es fácil de
/// probar.
library;

class PortalAtaque {
  PortalAtaque({
    this.pisoRuido = 0.015,
    this.factorSubida = 1.6,
    this.suavizado = 0.7,
  });

  /// Volumen por debajo del cual es ruido/silencio: no cuenta como ataque.
  final double pisoRuido;

  /// Cuánto tiene que superar el volumen a la envolvente reciente para contar
  /// como repunte (1.6 = un 60% más fuerte que lo que venía sonando).
  final double factorSubida;

  /// Peso de la envolvente suavizada anterior (EMA). Alto = reacciona despacio.
  final double suavizado;

  double _envolvente = 0;
  bool _armado = false;

  /// `true` si ya hubo un ataque desde el último [rearmar].
  bool get armado => _armado;

  /// Al cambiar de acorde: desarma, **pero conserva la envolvente**. Así la cola
  /// del acorde anterior (que viene decayendo) no se confunde con un ataque; hay
  /// que volver a rasguear para armar.
  void rearmar() {
    _armado = false;
  }

  /// Reinicio total (al empezar a escuchar): envolvente a cero, de modo que el
  /// primer rasgueo arma.
  void reiniciar() {
    _armado = false;
    _envolvente = 0;
  }

  /// Procesa el volumen [rms] de una ventana y devuelve si el portal está
  /// armado tras ella.
  bool actualizar(double rms) {
    final repunte = rms > pisoRuido && rms > _envolvente * factorSubida;
    _envolvente = suavizado * _envolvente + (1 - suavizado) * rms;
    if (repunte) _armado = true;
    return _armado;
  }
}
