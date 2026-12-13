import 'dart:math' as math;

import '../audio/validador_acorde.dart';
import '../models/chord.dart';
import '../models/chord_voicing.dart';
import 'chord_library.dart';
import 'repertorio_juego.dart';

/// Un acorde ya resuelto: sus notas (de la teoría) junto con las formas de
/// tocarlo (de chords-db) para guitarra y piano. Es lo que consumirán los
/// árboles siguientes (la visualización y el drill).
class ResolvedChord {
  const ResolvedChord({
    required this.chord,
    required this.guitarVoicings,
    required this.pianoVoicings,
  });

  final Chord chord;
  final List<GuitarVoicing> guitarVoicings;
  final List<PianoVoicing> pianoVoicings;

  /// Nombre corto, p. ej. "G7".
  String get name => chord.name;

  /// Nombre descriptivo, p. ej. "G séptima (dominante)".
  String get fullLabel => chord.fullLabel;

  /// Notas del acorde, p. ej. ["G", "B", "D", "F"].
  List<String> get noteNames => chord.noteNames;

  bool get hasGuitarVoicings => guitarVoicings.isNotEmpty;
  bool get hasPianoVoicings => pianoVoicings.isNotEmpty;
}

/// Una carta del **modo juego**: lo que la pantalla de práctica necesita para
/// mostrar un acorde y validarlo por oído, venga del repertorio curado
/// (guitarra) o del catálogo (piano). Desacopla la práctica de [Chord].
class CartaJuego {
  const CartaJuego({
    required this.nombre,
    required this.resolved,
    required this.notasObjetivo,
    required this.plantilla,
    required this.complejidad,
    this.etiqueta,
    this.tieneCejilla = false,
    this.esAbierto = false,
  });

  /// Nombre mostrado (Em, C7, F#m, A5…).
  final String nombre;

  /// Matiz para desambiguar en la UI ("cejilla", "traste 5"), o `null`.
  final String? etiqueta;

  /// El acorde resuelto con **su** forma (la curada en guitarra), para dibujar.
  final ResolvedChord resolved;

  /// Clases de altura que debe oír el detector: las que **suenan de verdad** en
  /// la forma (no la teoría completa), así una quinta son 2 notas y un Do7 sin
  /// quinta no exige el Sol que nadie pisa.
  final List<int> notasObjetivo;

  /// Plantilla de croma esperada (12 valores, con armónicos modelados) contra la
  /// que el detector mide el parecido de lo que suena.
  final List<double> plantilla;

  final ComplejidadCalidad complejidad;
  final bool tieneCejilla;
  final bool esAbierto;
}

/// Punto de entrada único del Árbol 0: a partir de una tónica y una calidad,
/// devuelve el acorde resuelto (notas + digitaciones). Envuelve [ChordLibrary]
/// para que el resto de la app no tenga que conocer sus detalles.
class ChordService {
  ChordService(this.library);

  final ChordLibrary library;

  /// Carga la biblioteca desde los assets y crea el servicio listo para usar.
  static Future<ChordService> load() async {
    return ChordService(await ChordLibrary.loadFromAssets());
  }

  /// Resuelve un acorde ya construido.
  ResolvedChord resolve(Chord chord) {
    return ResolvedChord(
      chord: chord,
      guitarVoicings: library.guitarVoicings(chord),
      pianoVoicings: library.pianoVoicings(chord),
    );
  }

  /// Resuelve un acorde a partir del nombre de la tónica ("C", "F#"...) y el
  /// [ChordQuality.id] de la calidad.
  ResolvedChord resolveNamed(String root, String qualityId) {
    return resolve(Chord.named(root, qualityId));
  }

  /// Lista de todos los acordes (12 tónicas × calidades del catálogo) que
  /// tienen al menos una digitación disponible en los instrumentos indicados.
  List<Chord> availableChords({bool guitar = true, bool piano = true}) {
    final result = <Chord>[];
    for (var root = 0; root < 12; root++) {
      for (final quality in ChordQualities.all) {
        final chord = Chord(root, quality);
        final hasGuitar = guitar && library.guitarVoicings(chord).isNotEmpty;
        final hasPiano = piano && library.pianoVoicings(chord).isNotEmpty;
        if (hasGuitar || hasPiano) {
          result.add(chord);
        }
      }
    }
    return result;
  }

  /// `true` si hay una cuerda muteada (`-1`) entre dos que suenan: silenciar una
  /// cuerda del medio con los dedos ocupados cuesta; muteada en un borde, no.
  static bool _tieneMuteoInterior(List<int> frets) {
    final primero = frets.indexWhere((f) => f >= 0);
    final ultimo = frets.lastIndexWhere((f) => f >= 0);
    if (primero < 0) return false;
    for (var i = primero; i <= ultimo; i++) {
      if (frets[i] < 0) return true;
    }
    return false;
  }

  // ===========================================================================
  // Dificultad como escala continua (dial "hasta dónde llegas")
  // ===========================================================================

  /// Cuántos peldaños tiene el dial de dificultad.
  static const int nivelesDificultad = 6;

  /// Dificultad de un acorde en una escala 1..[nivelesDificultad], mirando su
  /// **forma más fácil** en el instrumento. Es la base del dial cumulativo: el
  /// tope elegido incluye todos los acordes con dificultad menor o igual.
  int dificultadDe(Chord chord, {required bool guitar}) {
    final score = guitar ? _scoreGuitarra(chord) : _scorePiano(chord);
    return _nivelDeScore(score);
  }

  /// Puntuación de dificultad (cuanto más alta, más difícil) de la forma de
  /// guitarra más sencilla, más lo que aporta la calidad del acorde.
  double _scoreGuitarra(Chord chord) {
    final voicings = library.guitarVoicings(chord);
    if (voicings.isEmpty) return 999;
    var mejor = double.infinity;
    for (final v in voicings) {
      final s = _scoreVoicing(v);
      if (s < mejor) mejor = s;
    }
    return mejor + _scoreCalidad(chord.quality.id);
  }

  /// Lo que cuesta una posición concreta: cejilla, nº de dedos, estirón, tocar
  /// arriba del mástil, muteos interiores y no tener ninguna cuerda al aire.
  static double _scoreVoicing(GuitarVoicing v) {
    final pisados = v.frets.where((f) => f > 0).toList();
    var s = 0.0;
    if (v.hasBarre) s += 5;
    final nDedos = pisados.length;
    if (nDedos > 1) s += (nDedos - 1) * 1.0;
    if (pisados.isNotEmpty) {
      final span = pisados.reduce(math.max) - pisados.reduce(math.min);
      if (span > 1) s += (span - 1) * 1.0;
    }
    if (v.baseFret > 1) s += 2 + (v.baseFret - 1) * 0.3;
    if (_tieneMuteoInterior(v.frets)) s += 2;
    if (!v.frets.contains(0)) s += 1; // sin cuerda al aire que ayude
    return s;
  }

  /// Puntuación de dificultad de la forma de piano más sencilla (nº de teclas)
  /// más lo que aporta la calidad.
  double _scorePiano(Chord chord) {
    final voicings = library.pianoVoicings(chord);
    if (voicings.isEmpty) return 999;
    var teclas = 99;
    for (final v in voicings) {
      if (v.keys.length < teclas) teclas = v.keys.length;
    }
    final extra = (teclas - 3).clamp(0, 6) * 0.8;
    return _scoreCalidad(chord.quality.id) + extra;
  }

  /// Lo que suma la calidad del acorde a la dificultad, con la misma escala que
  /// [complejidadDe]: mayor/menor nada, séptimas y matices un poco, el resto más.
  static double _scoreCalidad(String qualityId) {
    switch (complejidadDe(qualityId)) {
      case ComplejidadCalidad.base:
        return 0;
      case ComplejidadCalidad.intermedia:
        return 1.0;
      case ComplejidadCalidad.avanzada:
        return 3.0;
    }
  }

  /// Convierte la puntuación continua en un peldaño del dial (1..6). Los cortes
  /// están pensados para que cada peldaño sume pocos acordes, no un bloque.
  static int _nivelDeScore(double s) {
    if (s <= 2.0) return 1;
    if (s <= 3.0) return 2;
    if (s <= 4.5) return 3;
    if (s <= 6.5) return 4;
    if (s <= 9.0) return 5;
    return 6;
  }

  /// Acordes para practicar: todos los del catálogo hasta la dificultad
  /// [nivelMax] (dial cumulativo, 1..[nivelesDificultad]) que tienen al menos una
  /// posición en el instrumento indicado. Es la fuente de los modos de práctica,
  /// garantizando que siempre hay algo que mostrar.
  ///
  /// [guitar] `true` filtra por posiciones de guitarra, `false` por piano.
  /// [onlyBarre] (solo guitarra) exige que exista alguna posición con cejilla.
  List<Chord> practiceChords({
    required int nivelMax,
    required bool guitar,
    bool onlyBarre = false,
  }) {
    final result = <Chord>[];
    for (var root = 0; root < 12; root++) {
      for (final quality in ChordQualities.all) {
        final chord = Chord(root, quality);
        if (guitar) {
          final voicings = library.guitarVoicings(chord);
          if (voicings.isEmpty) continue;
          if (onlyBarre && !voicings.any((v) => v.hasBarre)) continue;
        } else {
          if (library.pianoVoicings(chord).isEmpty) continue;
        }
        if (dificultadDe(chord, guitar: guitar) <= nivelMax) {
          result.add(chord);
        }
      }
    }
    return result;
  }

  // ===========================================================================
  // Modo juego: cartas desde el repertorio curado (guitarra) o el catálogo
  // ===========================================================================

  /// Cartas del modo juego hasta [nivelMax] (dial cumulativo). En **guitarra**
  /// salen del repertorio curado a mano (formas reales, sin basura); en piano,
  /// del catálogo por dificultad mientras no se cure también.
  List<CartaJuego> cartasJuego({
    required int nivelMax,
    required bool guitar,
    bool onlyBarre = false,
  }) {
    if (guitar) {
      final cartas = <CartaJuego>[];
      for (final a in acordesHasta(nivelMax)) {
        if (onlyBarre && a.forma.cejilla == null) continue;
        cartas.add(_cartaDeAcordeJuego(a));
      }
      return cartas;
    }
    return [
      for (final c in practiceChords(nivelMax: nivelMax, guitar: false))
        _cartaDeChord(c),
    ];
  }

  /// Cuántas cartas hay en el modo juego con esos ajustes.
  int conteoJuego({
    required int nivelMax,
    required bool guitar,
    bool onlyBarre = false,
  }) =>
      cartasJuego(nivelMax: nivelMax, guitar: guitar, onlyBarre: onlyBarre)
          .length;

  CartaJuego _cartaDeAcordeJuego(AcordeJuego a) {
    final chord = Chord(a.raiz, ChordQualities.byId(a.calidad)!);
    final voicing = a.forma.aVoicing();
    return CartaJuego(
      nombre: a.nombre,
      etiqueta: a.forma.etiqueta,
      resolved: ResolvedChord(
        chord: chord,
        guitarVoicings: [voicing],
        pianoVoicings: const [],
      ),
      notasObjetivo: a.forma.notasSonadas().toList(),
      // La plantilla sale de las notas MIDI EXACTAS de la forma: sabemos qué
      // cuerdas suenan y con qué doblados, así que el modelo es muy fiel.
      plantilla: plantillaArmonica(voicing.midi),
      complejidad: complejidadDe(a.calidad),
      tieneCejilla: a.forma.cejilla != null,
      esAbierto: a.forma.cejilla == null && a.forma.trastes.contains(0),
    );
  }

  CartaJuego _cartaDeChord(Chord chord) {
    final resolved = resolve(chord);
    final midiPiano = resolved.pianoVoicings.isNotEmpty
        ? resolved.pianoVoicings.first.midi
        : const <int>[];
    return CartaJuego(
      nombre: chord.name,
      resolved: resolved,
      notasObjetivo: chord.notePitchClasses,
      plantilla: midiPiano.isNotEmpty
          ? plantillaArmonica(midiPiano)
          : plantillaDeClases(chord.notePitchClasses),
      complejidad: complejidadDe(chord.quality.id),
    );
  }
}
