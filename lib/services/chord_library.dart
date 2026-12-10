import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../models/chord.dart';
import '../models/chord_voicing.dart';

/// Carga y consulta la base de datos de acordes (chords-db) para guitarra y
/// piano. Indexa las posiciones por clase de altura de la tónica y por el
/// sufijo con el que chords-db nombra cada calidad, de modo que, dado un
/// [Chord], puede devolver sus formas de tocarlo.
///
/// Está deliberadamente separada en dos partes:
///  - [ChordLibrary.parse], que trabaja sobre cadenas JSON ya leídas (fácil de
///    probar sin Flutter).
///  - [ChordLibrary.loadFromAssets], una fina envoltura que lee los assets.
class ChordLibrary {
  ChordLibrary._(this._guitar, this._piano);

  /// clase de altura de la tónica -> sufijo chords-db -> posiciones.
  final Map<int, Map<String, List<GuitarVoicing>>> _guitar;
  final Map<int, Map<String, List<PianoVoicing>>> _piano;

  /// Rutas de los assets con las bases de datos.
  static const String guitarAssetPath = 'assets/chords/guitar.json';
  static const String pianoAssetPath = 'assets/chords/piano.json';

  /// Construye la biblioteca a partir del contenido JSON de ambas bases.
  factory ChordLibrary.parse({
    required String guitarJson,
    required String pianoJson,
  }) {
    return ChordLibrary._(
      _index<GuitarVoicing>(guitarJson, GuitarVoicing.fromJson),
      _index<PianoVoicing>(pianoJson, PianoVoicing.fromJson),
    );
  }

  /// Carga la biblioteca desde los assets declarados en pubspec.yaml.
  static Future<ChordLibrary> loadFromAssets({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    final guitarJson = await b.loadString(guitarAssetPath);
    final pianoJson = await b.loadString(pianoAssetPath);
    return ChordLibrary.parse(guitarJson: guitarJson, pianoJson: pianoJson);
  }

  /// Posiciones de guitarra para [chord], o lista vacía si la base no tiene esa
  /// combinación de tónica y calidad.
  List<GuitarVoicing> guitarVoicings(Chord chord) {
    final suffix = chord.quality.guitarSuffix;
    if (suffix == null) return const [];
    return _guitar[chord.rootPitchClass]?[suffix] ?? const [];
  }

  /// Posiciones de piano para [chord], o lista vacía si no existen.
  List<PianoVoicing> pianoVoicings(Chord chord) {
    final suffix = chord.quality.pianoSuffix;
    if (suffix == null) return const [];
    return _piano[chord.rootPitchClass]?[suffix] ?? const [];
  }

  /// `true` si hay al menos una posición (de cualquier instrumento) para este
  /// acorde en la base de datos.
  bool hasVoicings(Chord chord) =>
      guitarVoicings(chord).isNotEmpty || pianoVoicings(chord).isNotEmpty;

  /// Indexa una base de datos de chords-db. [fromJson] convierte cada posición
  /// al tipo de voicing correspondiente. Las entradas cuya tónica no se
  /// reconozca se ignoran sin romper la carga.
  static Map<int, Map<String, List<T>>> _index<T>(
    String json,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final result = <int, Map<String, List<T>>>{};
    final decoded = jsonDecode(json) as Map<String, dynamic>;
    final chords = decoded['chords'];
    if (chords is! Map<String, dynamic>) return result;

    for (final group in chords.values) {
      if (group is! List) continue;
      for (final entry in group) {
        if (entry is! Map<String, dynamic>) continue;
        final key = entry['key'];
        final suffix = entry['suffix'];
        if (key is! String || suffix is! String) continue;
        final pc = pitchClassOf(key);
        if (pc == null) continue;

        final positions = entry['positions'];
        if (positions is! List) continue;
        final voicings = positions
            .whereType<Map<String, dynamic>>()
            .map(fromJson)
            .toList(growable: false);
        if (voicings.isEmpty) continue;

        (result[pc] ??= <String, List<T>>{})[suffix] = voicings;
      }
    }
    return result;
  }
}
