/// Orquesta el bucle de una práctica: de dónde sale cada reto, quién lo
/// confirma y cómo se juzga (Árbol 5: el `SesionDePractica` del plan).
///
/// Es un `ChangeNotifier` a propósito y no un widget: la pantalla se limita a
/// escucharla y pintar, y ella concentra toda la lógica que antes vivía
/// repartida entre campos de `State` y métodos privados. El día que llegue la
/// persistencia (Árbol 4), aquí es donde se escribirán los `intento`s: hoy
/// esta clase ya sabe cuándo ha pasado un intento, solo falta guardarlo.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../audio/detector_acordes.dart';
import '../audio/fuente_manual.dart';
import '../audio/fuente_respuesta.dart';
import '../models/intento.dart';
import '../models/practice.dart';
import '../models/quips.dart';
import '../models/chord.dart' show ComplejidadCalidad;
import 'chord_service.dart';
import 'generador_retos.dart';
import 'juez.dart';
import '../widgets/practice_fx.dart' show FxEvent;

class SesionDePractica extends ChangeNotifier {
  SesionDePractica({
    required ChordService service,
    required this.settings,
    FuenteDeRespuesta? fuente,
    Random? aleatorio,
    Juez juez = const Juez(),
    this.registrar,
  })  : _juez = juez,
        _rng = aleatorio ?? Random(),
        _quips = QuipBook(),
        _generador = GeneradorDeRetos(
          service.cartasJuego(
            nivelMax: settings.nivelMax,
            guitar: settings.instrument.isGuitar,
            onlyBarre: settings.onlyBarre && settings.instrument.isGuitar,
          ),
          aleatorio: aleatorio,
        ),
        // Solo los modos de juego confirman: descubrimiento no necesita
        // fuente ninguna, y usar una real ahí encendería el micro sin razón.
        _fuente = settings.mode == PracticeMode.descubrimiento
            ? FuenteManual()
            : (fuente ?? DetectorAcordes());

  final PracticeSettings settings;

  /// Dónde se escribe cada intento resuelto (Árbol 4). `null` en los modos
  /// que no juzgan nada (descubrimiento) y en los tests, que no necesitan
  /// tocar la BDD para probar el bucle.
  final void Function(Intento intento)? registrar;

  final Juez _juez;
  final Random _rng;
  final QuipBook _quips;
  final GeneradorDeRetos _generador;
  final FuenteDeRespuesta _fuente;

  final Stopwatch _clock = Stopwatch();
  Timer? _timer;

  bool get esModoJuego => settings.mode != PracticeMode.descubrimiento;

  List<CartaJuego> get repertorio => _generador.repertorio;
  bool get vacia => _generador.vacio;

  CartaJuego? _actual;
  CartaJuego? get actual => _actual;

  int _indice = 0;
  int get indice => _indice;

  int _posicion = 0;
  int get posicion => _posicion;

  int _hechos = 0;
  int get hechos => _hechos;

  int _racha = 0;
  int get racha => _racha;

  int _mejorRacha = 0;
  int get mejorRacha => _mejorRacha;

  int _restante = 0;
  int get restante => _restante;

  double _parecido = 0;
  double get parecido => _parecido;

  bool _ganando = false;
  bool get ganando => _ganando;

  bool _escuchando = false;
  bool get escuchando => _escuchando;

  int fxId = 0;
  FxEvent? fx;

  int quipId = 0;
  Quip? quip;

  bool _ultimoMalo = false;
  final List<String> _recientes = [];

  /// Arranca la sesión: primer reto (en los modos de juego), reloj y, si
  /// toca, la escucha. Se llama una sola vez, desde `initState`.
  Future<void> empezar() async {
    if (vacia) return;
    if (esModoJuego) {
      _actual = _generador.primero();
      _recordar(_actual!);
      if (settings.mode == PracticeMode.contrarreloj) _arrancarReloj();
    }
    _clock.start();
    quip = _quips.pick(QuipSituation.arranque);
    quipId++;
    if (esModoJuego) await _iniciarFuente();
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fuente.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // La fuente de respuesta (micro o, si no hay permiso, solo el botón)
  // ---------------------------------------------------------------------------

  Future<void> _iniciarFuente() async {
    _fuente
      ..onAcierto = _alConfirmarse
      ..onLectura = _alLeer;
    final ok = await _fuente.tienePermiso();
    if (!ok) return;
    await _fuente.iniciar(
      _actual?.plantilla ?? const [],
      rivales: _actual == null ? const [] : _generador.rivalesDe(_actual!),
      onError: (_) {},
    );
    _escuchando = true;
    notifyListeners();
  }

  void _alLeer(LecturaAcorde lectura) {
    final p = lectura.resultado.parecido;
    final gana = p > lectura.resultado.mejorRival;
    if ((p - _parecido).abs() > 0.01 || gana != _ganando) {
      _parecido = p;
      _ganando = gana;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Reloj del modo contrarreloj
  // ---------------------------------------------------------------------------

  void _arrancarReloj() {
    _timer?.cancel();
    _restante = settings.secondsPerChord;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _restante--;
      if (_restante <= 0) {
        final dijoAlgo = _anotar(Veredicto.agotado);
        _siguienteReto(comentarioLlegada: !dijoAlgo);
        _restante = settings.secondsPerChord;
      }
      notifyListeners();
    });
  }

  // ---------------------------------------------------------------------------
  // Confirmación: la llama el botón "Lo tengo" o la fuente al reconocer
  // ---------------------------------------------------------------------------

  /// El usuario da el reto por tocado (botón o micro: es el mismo camino).
  void confirmar() {
    _alConfirmarse();
  }

  void _alConfirmarse() {
    final dijoAlgo = _anotar(_juez.juzgar(_clock.elapsed));
    _siguienteReto(comentarioLlegada: !dijoAlgo);
    if (settings.mode == PracticeMode.contrarreloj) {
      _restante = settings.secondsPerChord;
      _arrancarReloj();
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Puntuación y reacciones
  // ---------------------------------------------------------------------------

  /// Anota el veredicto y lanza los efectos. Devuelve `true` si ha soltado un
  /// comentario (para que el reto siguiente no pise otro).
  bool _anotar(Veredicto v) {
    final seconds = _clock.elapsedMilliseconds / 1000.0;
    _hechos++;

    final carta = _actual;
    if (carta != null) {
      registrar?.call(Intento(
        acorde: carta.nombre,
        instrumento: settings.instrument,
        modo: settings.mode,
        acertado: v.acertado,
        calidad: v.calidad,
        duracion: _clock.elapsed,
        en: DateTime.now(),
      ));
    }

    QuipSituation situation;
    if (!v.acertado) {
      final rompeRacha = _racha >= 3;
      _racha = 0;
      situation = rompeRacha ? QuipSituation.rachaRota : QuipSituation.agotado;
    } else {
      _racha++;
      if (_racha > _mejorRacha) _mejorRacha = _racha;
      situation = _situacionDeExito(seconds);
    }

    // El golpe en la mano va con la calidad del veredicto: un acierto rápido
    // se celebra fuerte, uno lento apenas se nota, y fallar da un golpe seco.
    // En el móvil esto se siente antes de que la vista lea el comentario.
    if (!v.acertado) {
      HapticFeedback.heavyImpact();
    } else if (v.calidad >= 0.78) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }

    fx = FxEvent(good: v.acertado, intensity: v.calidad);
    fxId++;
    _ultimoMalo = !v.acertado || seconds >= 8;

    // "bien" es tan corriente que solo se dice de vez en cuando.
    if (situation == QuipSituation.bien && _rng.nextDouble() > 0.35) {
      return false;
    }

    quip = _quips.pick(
      situation,
      n: situation == QuipSituation.racha
          ? _racha
          : situation == QuipSituation.hito
              ? _hechos
              : null,
    );
    quipId++;
    return true;
  }

  /// Qué merece comentarse cuando el reto sale bien, por orden de interés.
  QuipSituation _situacionDeExito(double seconds) {
    if (_esHitoDeRacha(_racha)) return QuipSituation.racha;
    if (_esHitoDeHechos(_hechos)) return QuipSituation.hito;
    if (_hechos == 60 || _hechos == 120) return QuipSituation.maraton;
    if (_ultimoMalo && seconds < 3) return QuipSituation.remontada;
    if (seconds < 1.5) return QuipSituation.relampago;
    if (seconds < 3) return QuipSituation.rapido;
    if (seconds >= 8) return QuipSituation.lento;
    return QuipSituation.bien;
  }

  static bool _esHitoDeRacha(int s) =>
      s == 3 || s == 5 || s == 10 || s == 15 || s == 20 || (s >= 30 && s % 10 == 0);

  static bool _esHitoDeHechos(int d) =>
      d == 10 || d == 25 || d == 50 || d == 100 || (d >= 150 && d % 50 == 0);

  /// Comentario sobre el reto que acaba de aparecer (lleva cejilla, es raro,
  /// ya había salido...). Solo a veces, para que no canse.
  void _comentarioDeLlegada(CartaJuego carta) {
    if (_rng.nextDouble() > 0.45) return;

    final situations = <QuipSituation>[];
    if (_recientes.where((c) => c == carta.nombre).length > 1) {
      situations.add(QuipSituation.repetido);
    }
    if (carta.complejidad == ComplejidadCalidad.avanzada) {
      situations.add(QuipSituation.raro);
    }
    if (settings.instrument.isGuitar) {
      if (carta.tieneCejilla) situations.add(QuipSituation.cejilla);
      if (carta.esAbierto) situations.add(QuipSituation.abierto);
    }
    if (situations.isEmpty) return;

    quip = _quips.pick(
      situations[_rng.nextInt(situations.length)],
      chord: carta.nombre,
    );
    quipId++;
  }

  // ---------------------------------------------------------------------------
  // Avanzar
  // ---------------------------------------------------------------------------

  void _recordar(CartaJuego carta) {
    _recientes.add(carta.nombre);
    while (_recientes.length > 5) {
      _recientes.removeAt(0);
    }
  }

  void _siguienteReto({bool comentarioLlegada = true}) {
    _actual = _generador.siguiente(_actual!);
    _recordar(_actual!);
    _posicion = 0;
    _clock
      ..reset()
      ..start();
    if (comentarioLlegada) _comentarioDeLlegada(_actual!);
    _parecido = 0;
    _fuente.objetivoNuevo(
      _actual!.plantilla,
      rivales: _generador.rivalesDe(_actual!),
    );
  }

  /// Solo descubrimiento: moverse por el repertorio con índice, sin azar.
  void navegarIndice(int delta) {
    _indice = (_indice + delta).clamp(0, _generador.longitud - 1);
    _posicion = 0;
    _clock
      ..reset()
      ..start();
    final carta = _generador.en(_indice);
    _recordar(carta);
    _comentarioDeLlegada(carta);
    notifyListeners();
  }

  /// El diagrama de guitarra puede tener más de una posición; esto cambia
  /// cuál se enseña, sin que cuente como un reto nuevo.
  void navegarPosicion(int i) {
    _posicion = i;
    notifyListeners();
  }
}
