/// Escucha el micro y avisa cuando suena el acorde objetivo.
///
/// Junta las piezas del Árbol 10 en una sola herramienta reutilizable: captura
/// ([CapturaAudio]) → cromagrama ([Cromagrama]) → validación contra el acorde
/// pedido ([ValidadorAcorde]) → confirmación con un tiempo mínimo sonando bien.
/// La usan el entrenador de acordes y los modos de práctica, para no repetir el
/// mismo bucle en cada pantalla.
///
/// No sabe nada de interfaz: avisa por callbacks. [onLectura] en cada ventana
/// (para pintar o calibrar) y [onAcierto] una sola vez cuando el acorde se da
/// por bien tocado, hasta que se cambia de objetivo con [objetivoNuevo].
library;

import 'dart:typed_data';

import 'cromagrama.dart';
import 'captura_audio.dart';
import 'validador_acorde.dart';

/// Una lectura de una ventana: el resultado de validar y el cromagrama crudo
/// (12 valores) por si la interfaz quiere dibujarlo.
class LecturaAcorde {
  const LecturaAcorde(this.resultado, this.chroma);
  final ResultadoAcorde resultado;
  final List<double> chroma;
}

class DetectorAcordes {
  DetectorAcordes({
    this.sampleRate = 16000,
    this.tamano = 4096,
    this.validador = const ValidadorAcorde(),
    this.tiempoAcierto = const Duration(milliseconds: 350),
  })  : _crom = Cromagrama(sampleRate: sampleRate, tamano: tamano),
        _captura = CapturaAudio(sampleRate: sampleRate);

  final int sampleRate;
  final int tamano;
  final ValidadorAcorde validador;

  /// Tiempo que hay que mantener el acorde sonando bien para darlo por bueno.
  final Duration tiempoAcierto;

  final Cromagrama _crom;
  final CapturaAudio _captura;
  final List<double> _buffer = [];
  bool _procesando = false;

  List<int> _objetivo = const [];
  DateTime? _desde;
  bool _acertado = false;

  /// Se llama en cada ventana analizada (haya o no acierto).
  void Function(LecturaAcorde)? onLectura;

  /// Se llama una sola vez al dar el acorde por bueno.
  void Function()? onAcierto;

  /// Pide permiso de micrófono (lo solicita al usuario si hace falta).
  Future<bool> tienePermiso() => _captura.tienePermiso();

  /// Empieza a escuchar con un primer acorde objetivo (sus clases de altura).
  Future<void> iniciar(
    List<int> objetivo, {
    void Function(Object error)? onError,
  }) async {
    _objetivo = objetivo;
    _reiniciar();
    await _captura.iniciar(_onMuestras, onError: onError);
  }

  /// Cambia el acorde objetivo y reinicia la detección (al pasar de acorde).
  void objetivoNuevo(List<int> objetivo) {
    _objetivo = objetivo;
    _reiniciar();
  }

  Future<void> parar() => _captura.parar();

  void dispose() => _captura.dispose();

  void _reiniciar() {
    _acertado = false;
    _desde = null;
    _buffer.clear();
  }

  void _onMuestras(Float64List m) {
    _buffer.addAll(m);
    final maxLen = tamano * 2;
    if (_buffer.length > maxLen) {
      _buffer.removeRange(0, _buffer.length - maxLen);
    }
    if (!_procesando && _buffer.length >= tamano) _procesar();
  }

  void _procesar() {
    _procesando = true;
    try {
      final chroma = _crom.calcular(_buffer);
      if (chroma == null) return; // silencio: no cambiamos nada
      final r = validador.evaluar(chroma, _objetivo);
      onLectura?.call(LecturaAcorde(r, chroma));
      if (r.coincide) {
        _desde ??= DateTime.now();
        if (!_acertado && DateTime.now().difference(_desde!) >= tiempoAcierto) {
          _acertado = true;
          onAcierto?.call();
        }
      } else {
        _desde = null;
      }
    } finally {
      _procesando = false;
    }
  }
}
