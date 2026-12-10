/// Formas concretas de tocar un acorde (voicings), tal como las describe la
/// base de datos chords-db. Son "capa de datos/presentación": dicen cómo
/// colocar los dedos, no qué notas forman el acorde (eso lo da [Chord]).
library;

/// Una posición de un acorde de guitarra sobre el mástil.
///
/// Cada lista tiene una entrada por cuerda, de la 6ª (más grave) a la 1ª (más
/// aguda), igual que en chords-db.
class GuitarVoicing {
  const GuitarVoicing({
    required this.frets,
    required this.fingers,
    required this.baseFret,
    required this.barres,
    required this.capo,
    required this.midi,
  });

  /// Traste pisado en cada cuerda, relativo a [baseFret]. `-1` = cuerda
  /// muteada (no suena), `0` = cuerda al aire.
  final List<int> frets;

  /// Dedo usado en cada cuerda: `0` = ninguno / al aire, `1` = índice,
  /// `2` = corazón, `3` = anular, `4` = meñique.
  final List<int> fingers;

  /// Primer traste del diagrama. `1` significa que el diagrama empieza en el
  /// clavijero; valores mayores indican posiciones más arriba del mástil.
  final int baseFret;

  /// Trastes (relativos a [baseFret]) en los que se hace cejilla.
  final List<int> barres;

  /// `true` si la posición usa cejilla (ceja) con el índice.
  final bool capo;

  /// Notas MIDI que suenan al tocar esta posición.
  final List<int> midi;

  /// `true` si esta posición incluye al menos una cejilla.
  bool get hasBarre => barres.isNotEmpty;

  factory GuitarVoicing.fromJson(Map<String, dynamic> json) {
    return GuitarVoicing(
      frets: _intList(json['frets']),
      fingers: _intList(json['fingers']),
      baseFret: (json['baseFret'] as num?)?.toInt() ?? 1,
      barres: _intList(json['barres']),
      capo: json['capo'] == true,
      midi: _intList(json['midi']),
    );
  }
}

/// Una forma de tocar un acorde al piano: qué teclas pulsar y con qué dedos.
class PianoVoicing {
  const PianoVoicing({
    required this.keys,
    required this.fingers,
    required this.midi,
  });

  /// Nombres de las teclas (notas) a pulsar, p. ej. ["C", "E", "G"].
  final List<String> keys;

  /// Dedo para cada tecla: "1" = pulgar ... "5" = meñique. Puede incluir
  /// alteraciones en la notación de chords-db (p. ej. "b3"); se conserva tal
  /// cual como texto.
  final List<String> fingers;

  /// Notas MIDI que suenan.
  final List<int> midi;

  factory PianoVoicing.fromJson(Map<String, dynamic> json) {
    return PianoVoicing(
      keys: _stringList(json['frets']),
      fingers: _stringList(json['fingers']),
      midi: _intList(json['midi']),
    );
  }
}

List<int> _intList(dynamic value) {
  if (value is! List) return const [];
  return value
      .map((e) => (e is num) ? e.toInt() : int.tryParse('$e') ?? 0)
      .toList(growable: false);
}

List<String> _stringList(dynamic value) {
  if (value is! List) return const [];
  return value.map((e) => '$e').toList(growable: false);
}
