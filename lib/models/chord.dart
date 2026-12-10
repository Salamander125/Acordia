/// Teoría musical mínima para el entrenador de acordes.
///
/// Esta es la "raíz" del Árbol 0: Dart puro, sin interfaz y sin dependencias.
/// A partir de una nota raíz y una calidad de acorde, calcula las notas que
/// componen el acorde mediante fórmulas de intervalos. No sabe nada de
/// digitaciones ni de la base de datos chords-db; eso vive en otros archivos.
library;

/// Nombres canónicos de las 12 clases de altura (pitch classes), con la misma
/// grafía (sostenidos/bemoles) que usa la base de datos chords-db. El índice
/// de la lista es la clase de altura: 0 = C, 1 = C#, ... 11 = B.
const List<String> kCanonicalNoteNames = [
  'C',
  'C#',
  'D',
  'Eb',
  'E',
  'F',
  'F#',
  'G',
  'Ab',
  'A',
  'Bb',
  'B',
];

/// Mapa de cualquier grafía razonable de una nota a su clase de altura (0-11).
/// Acepta bemoles y sostenidos equivalentes (Db = C#, D# = Eb, etc.) y los
/// casos límite teóricos (B#, Cb, E#, Fb).
const Map<String, int> _noteNameToPitchClass = {
  'C': 0, 'B#': 0,
  'C#': 1, 'Db': 1,
  'D': 2,
  'D#': 3, 'Eb': 3,
  'E': 4, 'Fb': 4,
  'F': 5, 'E#': 5,
  'F#': 6, 'Gb': 6,
  'G': 7,
  'G#': 8, 'Ab': 8,
  'A': 9,
  'A#': 10, 'Bb': 10,
  'B': 11, 'Cb': 11,
};

/// Convierte el nombre de una nota (p. ej. "C#", "Db", "bb") en su clase de
/// altura 0-11, o devuelve `null` si no se reconoce. Ignora espacios y
/// normaliza la primera letra a mayúscula.
int? pitchClassOf(String note) {
  final cleaned = note.trim();
  if (cleaned.isEmpty) return null;
  // Normaliza: primera letra en mayúscula, resto tal cual (b / #).
  final normalized =
      cleaned[0].toUpperCase() + cleaned.substring(1).replaceAll('♯', '#').replaceAll('♭', 'b');
  return _noteNameToPitchClass[normalized];
}

/// Nombre canónico de una clase de altura 0-11.
String noteNameOf(int pitchClass) => kCanonicalNoteNames[pitchClass % 12];

/// Categorías para agrupar y filtrar los acordes durante la práctica.
enum ChordCategory {
  esenciales('Esenciales'),
  septimas('Séptimas'),
  suspendidos('Suspendidos'),
  sextasYAnadidos('Sextas y añadidos'),
  disminuidosYAumentados('Disminuidos y aumentados'),
  extendidos('Extendidos');

  const ChordCategory(this.label);

  /// Nombre legible de la categoría.
  final String label;
}

/// Una calidad (o tipo) de acorde: la "forma" independiente de la tónica.
///
/// [intervals] son los semitonos desde la tónica que componen el acorde
/// (0 = la propia tónica). [symbol] es el sufijo que se muestra pegado a la
/// tónica ("" para mayor, "m" para menor, "7", "maj7"...). [guitarSuffix] y
/// [pianoSuffix] son el sufijo con el que chords-db indexa este acorde en cada
/// instrumento (difieren: p. ej. menor es "minor" en guitarra y "m" en piano).
class ChordQuality {
  const ChordQuality({
    required this.id,
    required this.symbol,
    required this.label,
    required this.intervals,
    this.guitarSuffix,
    this.pianoSuffix,
  });

  /// Identificador interno estable (no se traduce ni se muestra).
  final String id;

  /// Sufijo para mostrar junto a la tónica, p. ej. "" , "m", "7", "maj7".
  final String symbol;

  /// Nombre legible en español, p. ej. "mayor", "menor séptima".
  final String label;

  /// Semitonos desde la tónica (0 incluido).
  final List<int> intervals;

  /// Sufijo correspondiente en chords-db (guitarra), o `null` si no existe allí.
  final String? guitarSuffix;

  /// Sufijo correspondiente en chords-db (piano), o `null` si no existe allí.
  final String? pianoSuffix;
}

/// Catálogo de calidades de acorde soportadas en el Árbol 0.
///
/// Es un subconjunto curado y pedagógico de todo lo que trae chords-db (que
/// incluye además muchas inversiones y acordes con bajo específico, fuera de
/// alcance por ahora). Todas las calidades de esta lista existen tanto en la
/// base de guitarra como en la de piano.
class ChordQualities {
  ChordQualities._();

  static const List<ChordQuality> all = [
    ChordQuality(
      id: 'major',
      symbol: '',
      label: 'mayor',
      intervals: [0, 4, 7],
      guitarSuffix: 'major',
      pianoSuffix: 'major',
    ),
    ChordQuality(
      id: 'minor',
      symbol: 'm',
      label: 'menor',
      intervals: [0, 3, 7],
      guitarSuffix: 'minor',
      pianoSuffix: 'm',
    ),
    ChordQuality(
      id: 'dim',
      symbol: 'dim',
      label: 'disminuido',
      intervals: [0, 3, 6],
      guitarSuffix: 'dim',
      pianoSuffix: 'dim',
    ),
    ChordQuality(
      id: 'dim7',
      symbol: 'dim7',
      label: 'disminuido séptima',
      intervals: [0, 3, 6, 9],
      guitarSuffix: 'dim7',
      pianoSuffix: 'dim7',
    ),
    ChordQuality(
      id: 'aug',
      symbol: 'aug',
      label: 'aumentado',
      intervals: [0, 4, 8],
      guitarSuffix: 'aug',
      pianoSuffix: 'aug',
    ),
    ChordQuality(
      id: 'sus2',
      symbol: 'sus2',
      label: 'suspendido 2ª',
      intervals: [0, 2, 7],
      guitarSuffix: 'sus2',
      pianoSuffix: 'sus2',
    ),
    ChordQuality(
      id: 'sus4',
      symbol: 'sus4',
      label: 'suspendido 4ª',
      intervals: [0, 5, 7],
      guitarSuffix: 'sus4',
      pianoSuffix: 'sus4',
    ),
    ChordQuality(
      id: 'dom7',
      symbol: '7',
      label: 'séptima (dominante)',
      intervals: [0, 4, 7, 10],
      guitarSuffix: '7',
      pianoSuffix: '7',
    ),
    ChordQuality(
      id: 'maj7',
      symbol: 'maj7',
      label: 'séptima mayor',
      intervals: [0, 4, 7, 11],
      guitarSuffix: 'maj7',
      pianoSuffix: 'maj7',
    ),
    ChordQuality(
      id: 'min7',
      symbol: 'm7',
      label: 'menor séptima',
      intervals: [0, 3, 7, 10],
      guitarSuffix: 'm7',
      pianoSuffix: 'm7',
    ),
    ChordQuality(
      id: 'm7b5',
      symbol: 'm7b5',
      label: 'semidisminuido (m7b5)',
      intervals: [0, 3, 6, 10],
      guitarSuffix: 'm7b5',
      pianoSuffix: 'm7b5',
    ),
    ChordQuality(
      id: 'mmaj7',
      symbol: 'mMaj7',
      label: 'menor con séptima mayor',
      intervals: [0, 3, 7, 11],
      guitarSuffix: 'mmaj7',
      pianoSuffix: 'mmaj7',
    ),
    ChordQuality(
      id: 'sixth',
      symbol: '6',
      label: 'sexta',
      intervals: [0, 4, 7, 9],
      guitarSuffix: '6',
      pianoSuffix: '6',
    ),
    ChordQuality(
      id: 'min6',
      symbol: 'm6',
      label: 'menor sexta',
      intervals: [0, 3, 7, 9],
      guitarSuffix: 'm6',
      pianoSuffix: 'm6',
    ),
    ChordQuality(
      id: 'sixNine',
      symbol: '6/9',
      label: 'sexta con novena',
      intervals: [0, 4, 7, 9, 14],
      guitarSuffix: '69',
      pianoSuffix: '69',
    ),
    ChordQuality(
      id: 'minSixNine',
      symbol: 'm6/9',
      label: 'menor sexta con novena',
      intervals: [0, 3, 7, 9, 14],
      guitarSuffix: 'm69',
      pianoSuffix: 'm69',
    ),
    ChordQuality(
      id: 'dom9',
      symbol: '9',
      label: 'novena',
      intervals: [0, 4, 7, 10, 14],
      guitarSuffix: '9',
      pianoSuffix: '9',
    ),
    ChordQuality(
      id: 'maj9',
      symbol: 'maj9',
      label: 'novena mayor',
      intervals: [0, 4, 7, 11, 14],
      guitarSuffix: 'maj9',
      pianoSuffix: 'maj9',
    ),
    ChordQuality(
      id: 'min9',
      symbol: 'm9',
      label: 'menor novena',
      intervals: [0, 3, 7, 10, 14],
      guitarSuffix: 'm9',
      pianoSuffix: 'm9',
    ),
    ChordQuality(
      id: 'add9',
      symbol: 'add9',
      label: 'con novena añadida',
      intervals: [0, 4, 7, 14],
      guitarSuffix: 'add9',
      pianoSuffix: 'add9',
    ),
    ChordQuality(
      id: 'dom11',
      symbol: '11',
      label: 'oncena',
      intervals: [0, 4, 7, 10, 14, 17],
      guitarSuffix: '11',
      pianoSuffix: '11',
    ),
    ChordQuality(
      id: 'maj11',
      symbol: 'maj11',
      label: 'oncena mayor',
      intervals: [0, 4, 7, 11, 14, 17],
      guitarSuffix: 'maj11',
      pianoSuffix: 'maj11',
    ),
    ChordQuality(
      id: 'min11',
      symbol: 'm11',
      label: 'menor oncena',
      intervals: [0, 3, 7, 10, 14, 17],
      guitarSuffix: 'm11',
      pianoSuffix: 'm11',
    ),
    ChordQuality(
      id: 'dom13',
      symbol: '13',
      label: 'trecena',
      intervals: [0, 4, 7, 10, 14, 21],
      guitarSuffix: '13',
      pianoSuffix: '13',
    ),
    ChordQuality(
      id: 'maj13',
      symbol: 'maj13',
      label: 'trecena mayor',
      intervals: [0, 4, 7, 11, 14, 21],
      guitarSuffix: 'maj13',
      pianoSuffix: 'maj13',
    ),
    ChordQuality(
      id: 'aug7',
      symbol: '7#5',
      label: 'séptima aumentada',
      intervals: [0, 4, 8, 10],
      guitarSuffix: 'aug7',
      pianoSuffix: 'aug7',
    ),
    ChordQuality(
      id: 'dom7sus4',
      symbol: '7sus4',
      label: 'séptima suspendida 4ª',
      intervals: [0, 5, 7, 10],
      guitarSuffix: '7sus4',
      pianoSuffix: '7sus4',
    ),
    ChordQuality(
      id: 'power',
      symbol: '5',
      label: 'quinta (power chord)',
      intervals: [0, 7],
      guitarSuffix: '5',
      pianoSuffix: '5',
    ),
  ];

  /// Busca una calidad por su [ChordQuality.id]. Devuelve `null` si no existe.
  static ChordQuality? byId(String id) {
    for (final q in all) {
      if (q.id == id) return q;
    }
    return null;
  }

  /// Busca una calidad por su símbolo visible ("", "m", "7"...). Devuelve
  /// `null` si no existe.
  static ChordQuality? bySymbol(String symbol) {
    for (final q in all) {
      if (q.symbol == symbol) return q;
    }
    return null;
  }
}

/// Pertenencia de cada calidad a una categoría. Se mantiene aparte del catálogo
/// para no repetir campos en cada entrada; un test comprueba que cubre todas
/// las calidades exactamente una vez.
class ChordCategoryInfo {
  ChordCategoryInfo._();

  static const Map<ChordCategory, List<String>> qualityIds = {
    ChordCategory.esenciales: ['major', 'minor', 'power'],
    ChordCategory.septimas: ['dom7', 'maj7', 'min7', 'm7b5', 'mmaj7'],
    ChordCategory.suspendidos: ['sus2', 'sus4', 'dom7sus4'],
    ChordCategory.sextasYAnadidos: [
      'sixth',
      'min6',
      'sixNine',
      'minSixNine',
      'add9',
    ],
    ChordCategory.disminuidosYAumentados: ['dim', 'dim7', 'aug', 'aug7'],
    ChordCategory.extendidos: [
      'dom9',
      'maj9',
      'min9',
      'dom11',
      'maj11',
      'min11',
      'dom13',
      'maj13',
    ],
  };

  /// Categoría a la que pertenece una calidad (por su id), o `null` si ninguna.
  static ChordCategory? categoryOf(String qualityId) {
    for (final entry in qualityIds.entries) {
      if (entry.value.contains(qualityId)) return entry.key;
    }
    return null;
  }

  /// Calidades de una categoría, en el orden en que aparecen en el catálogo.
  static List<ChordQuality> qualitiesOf(ChordCategory category) {
    final ids = qualityIds[category] ?? const <String>[];
    return ids
        .map(ChordQualities.byId)
        .whereType<ChordQuality>()
        .toList(growable: false);
  }

  /// Categorías seleccionadas al empezar: las más útiles para practicar.
  static const Set<ChordCategory> defaults = {
    ChordCategory.esenciales,
    ChordCategory.septimas,
  };
}

/// Un acorde concreto: una tónica (clase de altura 0-11) más una calidad.
///
/// A partir de ahí calcula sus notas. No contiene digitaciones: un acorde es
/// un conjunto de notas, y la forma de tocarlo (voicing) se resuelve aparte
/// contra chords-db.
class Chord {
  const Chord(this.rootPitchClass, this.quality);

  final int rootPitchClass;
  final ChordQuality quality;

  /// Crea un acorde a partir del nombre de la tónica ("C", "F#", "Bb"...) y el
  /// [ChordQuality.id] de la calidad. Lanza [ArgumentError] si algo no se
  /// reconoce, para detectar errores de programación pronto.
  factory Chord.named(String root, String qualityId) {
    final pc = pitchClassOf(root);
    if (pc == null) {
      throw ArgumentError('Nota raíz no reconocida: "$root"');
    }
    final quality = ChordQualities.byId(qualityId);
    if (quality == null) {
      throw ArgumentError('Calidad de acorde no reconocida: "$qualityId"');
    }
    return Chord(pc, quality);
  }

  /// Nombre canónico de la tónica, p. ej. "C", "F#", "Bb".
  String get rootName => noteNameOf(rootPitchClass);

  /// Clases de altura (0-11) de las notas del acorde, en orden y sin repetir,
  /// conservando el orden del apilado de intervalos.
  List<int> get notePitchClasses {
    final seen = <int>{};
    final result = <int>[];
    for (final interval in quality.intervals) {
      final pc = (rootPitchClass + interval) % 12;
      if (seen.add(pc)) result.add(pc);
    }
    return result;
  }

  /// Nombres de las notas del acorde, p. ej. ["C", "E", "G"] para Do mayor.
  List<String> get noteNames =>
      notePitchClasses.map(noteNameOf).toList(growable: false);

  /// Nombre corto del acorde, p. ej. "C", "Am", "G7", "F#m7b5".
  String get name => '$rootName${quality.symbol}';

  /// Nombre descriptivo en español, p. ej. "C mayor", "A menor séptima".
  String get fullLabel => '$rootName ${quality.label}';

  @override
  String toString() => name;

  @override
  bool operator ==(Object other) =>
      other is Chord &&
      other.rootPitchClass == rootPitchClass &&
      other.quality.id == quality.id;

  @override
  int get hashCode => Object.hash(rootPitchClass, quality.id);
}
