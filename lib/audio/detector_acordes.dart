/// Escucha el micro y avisa cuando suena el acorde objetivo.
///
/// Junta las piezas del Árbol 10 en una sola herramienta reutilizable: captura
/// ([CapturaAudio]) → cromagrama ([Cromagrama]) → suavizado de las últimas
/// ventanas ([SuavizadorCroma]) → parecido con la plantilla del acorde pedido
/// ([ValidadorAcorde]) → confirmación, que exige un rasgueo nuevo
/// ([PortalAtaque]) y acepta al instante si el parecido es clarísimo.
/// La usan el entrenador de acordes y los modos de práctica, para no repetir el
/// mismo bucle en cada pantalla.
///
/// No sabe nada de interfaz: avisa por callbacks. [onLectura] en cada ventana
/// (para pintar o calibrar) y [onAcierto] una sola vez cuando el acorde se da
/// por bien tocado, hasta que se cambia de objetivo con [objetivoNuevo].
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'cromagrama.dart';
import 'captura_audio.dart';
import 'portal_ataque.dart';
import 'suavizador_croma.dart';
import 'fuente_respuesta.dart';
import 'validador_acorde.dart';

/// Una lectura de una ventana: el resultado de validar y el cromagrama crudo
/// (12 valores) por si la interfaz quiere dibujarlo.
class LecturaAcorde {
  const LecturaAcorde(this.resultado, this.chroma);
  final ResultadoAcorde resultado;
  final List<double> chroma;
}

/// La fuente de respuesta real: escucha el micro y avisa por los callbacks
/// de [FuenteDeRespuesta] cuando el acorde objetivo se confirma.
class DetectorAcordes implements FuenteDeRespuesta {
  DetectorAcordes({
    this.sampleRate = 16000,
    this.tamano = 4096,
    this.salto = 1024,
    this.validador = const ValidadorAcorde(),
    this.fotogramasAcierto = 3,
    int ventanasSuavizado = 3,
  })  : _crom = Cromagrama(sampleRate: sampleRate, tamano: tamano),
        _captura = CapturaAudio(sampleRate: sampleRate),
        _suavizador = SuavizadorCroma(ventanas: ventanasSuavizado);

  final int sampleRate;
  final int tamano;

  /// Cada cuántas muestras nuevas se vuelve a analizar (ventana deslizante).
  /// 1024 a 16 kHz ≈ 64 ms: fotogramas solapados y reacción rápida.
  final int salto;

  final ValidadorAcorde validador;

  /// Cuántos fotogramas buenos seguidos hacen falta para dar el acorde por
  /// tocado. Con salto de ~64 ms, 3 fotogramas ≈ 0,2 s una vez suena bien.
  final int fotogramasAcierto;

  final Cromagrama _crom;
  final CapturaAudio _captura;
  final PortalAtaque _portal = PortalAtaque();
  final SuavizadorCroma _suavizador;
  final List<double> _buffer = [];
  bool _procesando = false;

  /// Plantilla de croma esperada del acorde objetivo (12 valores).
  List<double> _plantilla = const [];

  /// Plantillas de los demás acordes en juego: el objetivo tiene que puntuar
  /// más que todas ellas (ver [ValidadorAcorde.evaluar]).
  List<List<double>> _rivales = const [];
  int _buenos = 0;
  int _nuevos = 0;
  bool _acertado = false;

  /// Se llama en cada ventana analizada (haya o no acierto).
  @override
  void Function(LecturaAcorde)? onLectura;

  /// Se llama una sola vez al dar el acorde por bueno.
  @override
  void Function()? onAcierto;

  /// Pide permiso de micrófono (lo solicita al usuario si hace falta).
  @override
  Future<bool> tienePermiso() => _captura.tienePermiso();

  /// Empieza a escuchar con un primer acorde objetivo (su plantilla de croma).
  @override
  Future<void> iniciar(
    List<double> plantilla, {
    List<List<double>> rivales = const [],
    void Function(Object error)? onError,
  }) async {
    _plantilla = plantilla;
    _rivales = rivales;
    _reiniciar();
    _portal.reiniciar(); // primer rasgueo arma
    await _captura.iniciar(_onMuestras, onError: onError);
  }

  /// Cambia el acorde objetivo y reinicia la detección (al pasar de acorde).
  @override
  void objetivoNuevo(
    List<double> plantilla, {
    List<List<double>> rivales = const [],
  }) {
    _plantilla = plantilla;
    _rivales = rivales;
    _reiniciar();
    // Desarma pero conserva la envolvente: la cola del acorde anterior no cuela;
    // hay que volver a rasguear.
    _portal.rearmar();
  }

  @override
  Future<void> parar() => _captura.parar();

  @override
  void dispose() => _captura.dispose();

  void _reiniciar() {
    _acertado = false;
    _buenos = 0;
    _nuevos = 0;
    _buffer.clear();
    // Tiramos la historia del suavizado: el acorde anterior no debe promediarse
    // con el nuevo.
    _suavizador.reiniciar();
  }

  void _onMuestras(Float64List m) {
    _buffer.addAll(m);
    _nuevos += m.length;
    // Guardamos solo lo justo para una ventana más un salto.
    final maxLen = tamano + salto;
    if (_buffer.length > maxLen) {
      _buffer.removeRange(0, _buffer.length - maxLen);
    }
    // Analizamos cuando hay ventana completa y han entrado al menos un salto de
    // muestras nuevas: ventana deslizante con cadencia fija.
    if (!_procesando && _buffer.length >= tamano && _nuevos >= salto) {
      _nuevos = 0;
      _procesar();
    }
  }

  void _procesar() {
    _procesando = true;
    try {
      final armado = _portal.actualizar(_rms());
      final crudo = _crom.calcular(_buffer);
      if (crudo == null) {
        _buenos = 0; // silencio: se corta la racha de fotogramas buenos
        return;
      }
      // Promediamos con las ventanas recientes: el ruido del ataque se cancela y
      // queda la armonía, que es lo que se repite.
      final chroma = _suavizador.suavizar(crudo);
      final r = validador.evaluar(chroma, _plantilla, rivales: _rivales);
      onLectura?.call(LecturaAcorde(r, chroma));
      if (r.coincide && armado) {
        // Solo cuenta si hubo un rasgueo nuevo (portal armado): así la cola del
        // acorde anterior no confirma el siguiente aunque se parezca.
        _buenos++;
        // Umbral de dos niveles: si está clarísimo, no esperamos a la racha.
        if (!_acertado && (r.inmediato || _buenos >= fotogramasAcierto)) {
          _acertado = true;
          onAcierto?.call();
        }
      } else if (!r.coincide) {
        _buenos = 0;
      }
    } finally {
      _procesando = false;
    }
  }

  /// Volumen (RMS) de las últimas [tamano] muestras, para detectar el ataque.
  double _rms() {
    final n = _buffer.length < tamano ? _buffer.length : tamano;
    if (n == 0) return 0;
    final desde = _buffer.length - n;
    var s = 0.0;
    for (var i = desde; i < _buffer.length; i++) {
      s += _buffer[i] * _buffer[i];
    }
    return math.sqrt(s / n);
  }
}
