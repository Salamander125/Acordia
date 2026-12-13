/// Repertorio **curado a mano** para el modo juego: solo acordes de uso real,
/// cada uno con su forma canónica (la que enseñaría un profe). Es la fuente de
/// verdad del juego, al margen del dataset auto-generado (chords-db), que se
/// reserva para el modo aprendizaje.
///
/// Se codifica desde `docs/repertorio_juego.md` (v2). Cada forma lleva sus
/// trastes en **absoluto**, de la 6ª cuerda (Mi grave) a la 1ª (Mi agudo),
/// con `-1` = cuerda muda y `0` = al aire. Las notas (clases de altura) se
/// calculan desde la afinación estándar, así que un test puede comprobar que
/// cada forma suena de verdad al acorde que dice ser.
library;

import 'dart:math' as math;

import '../models/chord_voicing.dart';

/// MIDI de las seis cuerdas al aire en afinación estándar, de la 6ª a la 1ª.
const List<int> afinacionEstandarMidi = [40, 45, 50, 55, 59, 64];

/// Cuántos niveles tiene el dial del modo juego.
const int nivelesJuego = 6;

/// Intervalos (en semitonos desde la raíz) que forman cada calidad.
const Map<String, List<int>> intervalosCalidad = {
  'major': [0, 4, 7],
  'minor': [0, 3, 7],
  'power': [0, 7],
  'dom7': [0, 4, 7, 10],
  'min7': [0, 3, 7, 10],
  'maj7': [0, 4, 7, 11],
  'sus2': [0, 2, 7],
  'sus4': [0, 5, 7],
  'add9': [0, 4, 7, 2],
};

/// Intervalos **imprescindibles** de cada calidad: los que no se pueden omitir
/// sin cambiar el acorde. La quinta (7) suele poder faltar en una forma real,
/// pero la raíz, la tercera (mayor/menor) y la séptima no.
const Map<String, List<int>> esencialesCalidad = {
  'major': [0, 4],
  'minor': [0, 3],
  'power': [0, 7],
  'dom7': [0, 4, 10],
  'min7': [0, 3, 10],
  'maj7': [0, 4, 11],
  'sus2': [0, 2],
  'sus4': [0, 5],
  'add9': [0, 4, 2],
};

/// Una forma concreta de tocar un acorde del repertorio, en trastes absolutos.
class FormaJuego {
  const FormaJuego(this.trastes, {this.cejilla, this.etiqueta});

  /// Traste pisado en cada cuerda, de la 6ª a la 1ª. `-1` muda, `0` al aire.
  final List<int> trastes;

  /// Traste (absoluto) donde se hace la cejilla, o `null` si no hay.
  final int? cejilla;

  /// Matiz para la UI cuando hace falta desambiguar (p. ej. "traste 5" o
  /// "cejilla" para un acorde que también tiene versión abierta).
  final String? etiqueta;

  /// Clases de altura (0-11) que suenan realmente al tocar esta forma.
  Set<int> notasSonadas() {
    final s = <int>{};
    for (var i = 0; i < trastes.length; i++) {
      final f = trastes[i];
      if (f >= 0) s.add((afinacionEstandarMidi[i] + f) % 12);
    }
    return s;
  }

  /// Convierte la forma a un [GuitarVoicing] listo para dibujar, calculando el
  /// traste base, los trastes relativos y las notas MIDI.
  GuitarVoicing aVoicing() {
    final positivos = trastes.where((f) => f > 0);
    final maxF = positivos.isEmpty ? 0 : positivos.reduce(math.max);
    final minF = positivos.isEmpty ? 0 : positivos.reduce(math.min);
    final base = maxF <= 4 ? 1 : minF;
    final rel = [
      for (final f in trastes)
        f < 0 ? -1 : (f == 0 ? 0 : f - base + 1),
    ];
    final midi = [
      for (var i = 0; i < trastes.length; i++)
        if (trastes[i] >= 0) afinacionEstandarMidi[i] + trastes[i],
    ];
    return GuitarVoicing(
      frets: rel,
      fingers: List<int>.filled(trastes.length, 0),
      baseFret: base,
      barres: cejilla == null ? const [] : [cejilla! - base + 1],
      capo: cejilla != null,
      midi: midi,
    );
  }
}

/// Un acorde del repertorio de juego: cómo se llama, qué es y en qué nivel vive.
class AcordeJuego {
  const AcordeJuego({
    required this.nombre,
    required this.raiz,
    required this.calidad,
    required this.nivel,
    required this.forma,
    this.fase,
  });

  /// Nombre mostrado (Em, C7, F#m, A5…).
  final String nombre;

  /// Clase de altura de la fundamental (0 = Do … 11 = Si).
  final int raiz;

  /// Id de calidad; clave de [intervalosCalidad].
  final String calidad;

  /// Nivel del dial, 1..[nivelesJuego].
  final int nivel;

  /// Sub-bloque dentro del nivel ("1A", "5B"…), o `null`.
  final String? fase;

  final FormaJuego forma;

  /// Las notas (clases de altura) que debería tener el acorde completo.
  Set<int> get notasEsperadas =>
      intervalosCalidad[calidad]!.map((i) => (raiz + i) % 12).toSet();

  /// Las notas imprescindibles para que el acorde sea ese y no otro.
  Set<int> get notasEsenciales =>
      esencialesCalidad[calidad]!.map((i) => (raiz + i) % 12).toSet();
}

// Clases de altura de las raíces, para leer la lista de un vistazo.
const int _c = 0, _cs = 1, _d = 2, _eb = 3, _e = 4, _f = 5;
const int _fs = 6, _g = 7, _ab = 8, _a = 9, _bb = 10, _b = 11;

/// El repertorio completo del modo juego, en orden de nivel.
const List<AcordeJuego> repertorioJuego = [
  // ---- Nivel 1 — Los primeros imprescindibles -----------------------------
  // Fase 1A: primeros cambios.
  AcordeJuego(nombre: 'Em', raiz: _e, calidad: 'minor', nivel: 1, fase: '1A', forma: FormaJuego([0, 2, 2, 0, 0, 0])),
  AcordeJuego(nombre: 'Am', raiz: _a, calidad: 'minor', nivel: 1, fase: '1A', forma: FormaJuego([-1, 0, 2, 2, 1, 0])),
  AcordeJuego(nombre: 'E', raiz: _e, calidad: 'major', nivel: 1, fase: '1A', forma: FormaJuego([0, 2, 2, 1, 0, 0])),
  AcordeJuego(nombre: 'A', raiz: _a, calidad: 'major', nivel: 1, fase: '1A', forma: FormaJuego([-1, 0, 2, 2, 2, 0])),
  AcordeJuego(nombre: 'D', raiz: _d, calidad: 'major', nivel: 1, fase: '1A', forma: FormaJuego([-1, -1, 0, 2, 3, 2])),
  // Fase 1B: apertura y consolidación.
  AcordeJuego(nombre: 'G', raiz: _g, calidad: 'major', nivel: 1, fase: '1B', forma: FormaJuego([3, 2, 0, 0, 0, 3])),
  AcordeJuego(nombre: 'C', raiz: _c, calidad: 'major', nivel: 1, fase: '1B', forma: FormaJuego([-1, 3, 2, 0, 1, 0])),
  AcordeJuego(nombre: 'Dm', raiz: _d, calidad: 'minor', nivel: 1, fase: '1B', forma: FormaJuego([-1, -1, 0, 2, 3, 1])),

  // ---- Nivel 2 — Séptimas al aire ------------------------------------------
  AcordeJuego(nombre: 'E7', raiz: _e, calidad: 'dom7', nivel: 2, forma: FormaJuego([0, 2, 0, 1, 0, 0])),
  AcordeJuego(nombre: 'A7', raiz: _a, calidad: 'dom7', nivel: 2, forma: FormaJuego([-1, 0, 2, 0, 2, 0])),
  AcordeJuego(nombre: 'D7', raiz: _d, calidad: 'dom7', nivel: 2, forma: FormaJuego([-1, -1, 0, 2, 1, 2])),
  AcordeJuego(nombre: 'G7', raiz: _g, calidad: 'dom7', nivel: 2, forma: FormaJuego([3, 2, 0, 0, 0, 1])),
  AcordeJuego(nombre: 'C7', raiz: _c, calidad: 'dom7', nivel: 2, forma: FormaJuego([-1, 3, 2, 3, 1, 0])),
  AcordeJuego(nombre: 'B7', raiz: _b, calidad: 'dom7', nivel: 2, forma: FormaJuego([-1, 2, 1, 2, 0, 2])),
  AcordeJuego(nombre: 'Em7', raiz: _e, calidad: 'min7', nivel: 2, forma: FormaJuego([0, 2, 2, 0, 3, 0])),
  AcordeJuego(nombre: 'Am7', raiz: _a, calidad: 'min7', nivel: 2, forma: FormaJuego([-1, 0, 2, 0, 1, 0])),
  AcordeJuego(nombre: 'Cmaj7', raiz: _c, calidad: 'maj7', nivel: 2, forma: FormaJuego([-1, 3, 2, 0, 0, 0])),
  AcordeJuego(nombre: 'Fmaj7', raiz: _f, calidad: 'maj7', nivel: 2, forma: FormaJuego([-1, -1, 3, 2, 1, 0])),
  AcordeJuego(nombre: 'Dm7', raiz: _d, calidad: 'min7', nivel: 2, forma: FormaJuego([-1, -1, 0, 2, 1, 1])),

  // ---- Nivel 3 — Sus y add (color abierto) ---------------------------------
  AcordeJuego(nombre: 'Dsus2', raiz: _d, calidad: 'sus2', nivel: 3, forma: FormaJuego([-1, -1, 0, 2, 3, 0])),
  AcordeJuego(nombre: 'Dsus4', raiz: _d, calidad: 'sus4', nivel: 3, forma: FormaJuego([-1, -1, 0, 2, 3, 3])),
  AcordeJuego(nombre: 'Asus2', raiz: _a, calidad: 'sus2', nivel: 3, forma: FormaJuego([-1, 0, 2, 2, 0, 0])),
  AcordeJuego(nombre: 'Asus4', raiz: _a, calidad: 'sus4', nivel: 3, forma: FormaJuego([-1, 0, 2, 2, 3, 0])),
  AcordeJuego(nombre: 'Esus4', raiz: _e, calidad: 'sus4', nivel: 3, forma: FormaJuego([0, 2, 2, 2, 0, 0])),
  AcordeJuego(nombre: 'Cadd9', raiz: _c, calidad: 'add9', nivel: 3, forma: FormaJuego([-1, 3, 2, 0, 3, 3])),

  // ---- Nivel 4 — Quintas / power chords ------------------------------------
  AcordeJuego(nombre: 'E5', raiz: _e, calidad: 'power', nivel: 4, forma: FormaJuego([0, 2, 2, -1, -1, -1])),
  AcordeJuego(nombre: 'A5', raiz: _a, calidad: 'power', nivel: 4, forma: FormaJuego([-1, 0, 2, 2, -1, -1])),
  AcordeJuego(nombre: 'D5', raiz: _d, calidad: 'power', nivel: 4, forma: FormaJuego([-1, -1, 0, 2, 3, -1])),
  AcordeJuego(nombre: 'F5', raiz: _f, calidad: 'power', nivel: 4, forma: FormaJuego([1, 3, 3, -1, -1, -1])),
  AcordeJuego(nombre: 'G5', raiz: _g, calidad: 'power', nivel: 4, forma: FormaJuego([3, 5, 5, -1, -1, -1])),
  AcordeJuego(nombre: 'A5', raiz: _a, calidad: 'power', nivel: 4, forma: FormaJuego([5, 7, 7, -1, -1, -1], etiqueta: 'traste 5')),
  AcordeJuego(nombre: 'B5', raiz: _b, calidad: 'power', nivel: 4, forma: FormaJuego([-1, 2, 4, 4, -1, -1])),
  AcordeJuego(nombre: 'C5', raiz: _c, calidad: 'power', nivel: 4, forma: FormaJuego([-1, 3, 5, 5, -1, -1])),
  AcordeJuego(nombre: 'D5', raiz: _d, calidad: 'power', nivel: 4, forma: FormaJuego([-1, 5, 7, 7, -1, -1], etiqueta: 'traste 5')),

  // ---- Nivel 5 — Primeras cejillas -----------------------------------------
  // Fase 5A: trastes 2-4 (menor tensión).
  AcordeJuego(nombre: 'F#m', raiz: _fs, calidad: 'minor', nivel: 5, fase: '5A', forma: FormaJuego([2, 4, 4, 2, 2, 2], cejilla: 2)),
  AcordeJuego(nombre: 'Bm', raiz: _b, calidad: 'minor', nivel: 5, fase: '5A', forma: FormaJuego([-1, 2, 4, 4, 3, 2], cejilla: 2)),
  AcordeJuego(nombre: 'C#m', raiz: _cs, calidad: 'minor', nivel: 5, fase: '5A', forma: FormaJuego([-1, 4, 6, 6, 5, 4], cejilla: 4)),
  // Fase 5B: traste 1 y forma de La mayor.
  AcordeJuego(nombre: 'F', raiz: _f, calidad: 'major', nivel: 5, fase: '5B', forma: FormaJuego([1, 3, 3, 2, 1, 1], cejilla: 1)),
  AcordeJuego(nombre: 'Fm', raiz: _f, calidad: 'minor', nivel: 5, fase: '5B', forma: FormaJuego([1, 3, 3, 1, 1, 1], cejilla: 1)),
  AcordeJuego(nombre: 'B', raiz: _b, calidad: 'major', nivel: 5, fase: '5B', forma: FormaJuego([-1, 2, 4, 4, 4, 2], cejilla: 2)),
  AcordeJuego(nombre: 'Bb', raiz: _bb, calidad: 'major', nivel: 5, fase: '5B', forma: FormaJuego([-1, 1, 3, 3, 3, 1], cejilla: 1)),

  // ---- Nivel 6 — Cejillas móviles ------------------------------------------
  AcordeJuego(nombre: 'Ab', raiz: _ab, calidad: 'major', nivel: 6, forma: FormaJuego([4, 6, 6, 5, 4, 4], cejilla: 4)),
  AcordeJuego(nombre: 'G', raiz: _g, calidad: 'major', nivel: 6, forma: FormaJuego([3, 5, 5, 4, 3, 3], cejilla: 3, etiqueta: 'cejilla')),
  AcordeJuego(nombre: 'Gm', raiz: _g, calidad: 'minor', nivel: 6, forma: FormaJuego([3, 5, 5, 3, 3, 3], cejilla: 3)),
  AcordeJuego(nombre: 'G#m', raiz: _ab, calidad: 'minor', nivel: 6, forma: FormaJuego([4, 6, 6, 4, 4, 4], cejilla: 4)),
  AcordeJuego(nombre: 'Db', raiz: _cs, calidad: 'major', nivel: 6, forma: FormaJuego([-1, 4, 6, 6, 6, 4], cejilla: 4)),
  AcordeJuego(nombre: 'Eb', raiz: _eb, calidad: 'major', nivel: 6, forma: FormaJuego([-1, 6, 8, 8, 8, 6], cejilla: 6)),
  AcordeJuego(nombre: 'Cm', raiz: _c, calidad: 'minor', nivel: 6, forma: FormaJuego([-1, 3, 5, 5, 4, 3], cejilla: 3)),
  AcordeJuego(nombre: 'Bbm', raiz: _bb, calidad: 'minor', nivel: 6, forma: FormaJuego([-1, 1, 3, 3, 2, 1], cejilla: 1)),
];

/// Los acordes de un nivel del dial (cumulativo lo decide quien consulta).
List<AcordeJuego> acordesDeNivel(int nivel) =>
    repertorioJuego.where((a) => a.nivel == nivel).toList();

/// Los acordes hasta el nivel [nivelMax] (dial cumulativo del modo juego).
List<AcordeJuego> acordesHasta(int nivelMax) =>
    repertorioJuego.where((a) => a.nivel <= nivelMax).toList();
