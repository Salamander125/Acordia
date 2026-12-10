import '../models/chord.dart';
import '../models/chord_voicing.dart';
import 'chord_library.dart';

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

  /// Acordes para practicar: los de las [categories] elegidas que tengan al
  /// menos una posición en el instrumento indicado. Es la fuente de los modos
  /// de práctica (Árbol 2), garantizando que siempre hay algo que mostrar.
  ///
  /// [guitar] `true` filtra por posiciones de guitarra, `false` por piano.
  /// [onlyBarre] (solo guitarra) exige que exista alguna posición con cejilla.
  List<Chord> practiceChords({
    required Set<ChordCategory> categories,
    required bool guitar,
    bool onlyBarre = false,
  }) {
    final result = <Chord>[];
    for (var root = 0; root < 12; root++) {
      for (final category in categories) {
        for (final quality in ChordCategoryInfo.qualitiesOf(category)) {
          final chord = Chord(root, quality);
          if (guitar) {
            final voicings = library.guitarVoicings(chord);
            final ok = onlyBarre
                ? voicings.any((v) => v.hasBarre)
                : voicings.isNotEmpty;
            if (ok) result.add(chord);
          } else {
            if (library.pianoVoicings(chord).isNotEmpty) result.add(chord);
          }
        }
      }
    }
    return result;
  }
}
