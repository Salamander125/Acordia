import 'chord.dart';

/// Instrumento elegido para la práctica. De momento guitarra y piano; la lista
/// crecerá cuando se añadan más instrumentos.
enum PracticeInstrument {
  guitarra('Guitarra'),
  piano('Piano');

  const PracticeInstrument(this.label);
  final String label;

  bool get isGuitar => this == PracticeInstrument.guitarra;
}

/// Los tres modos de práctica.
enum PracticeMode {
  /// Navegas libre por los acordes del filtro, sin prisa. Para aprender.
  descubrimiento(
    'A tu aire',
    'Pasea por los acordes sin reloj ni presión, mirando cómo se toca cada uno.',
  ),

  /// Cuenta atrás por acorde; al agotarse el tiempo, pasa al siguiente.
  contrarreloj(
    'Contrarreloj',
    'Coloca cada acorde antes de que se acabe el tiempo. Rapidez y memoria.',
  ),

  /// Te quedas en el acorde hasta confirmar que lo has tocado.
  hastaAcertar(
    'Hasta que suene',
    'Sin prisa: no pasas de acorde hasta que lo das por bien tocado.',
  ),

  /// Solo el nombre, sin diagrama: hay que saber tocarlo de memoria.
  aCiegas(
    'A ciegas',
    'Solo el nombre del acorde. Sin diagrama: tienes que saber dónde va.',
  );

  const PracticeMode(this.label, this.description);
  final String label;
  final String description;
}

/// Configuración completa de una sesión de práctica, tal como la define la
/// pantalla de configuración antes de empezar.
class PracticeSettings {
  const PracticeSettings({
    this.instrument = PracticeInstrument.guitarra,
    this.mode = PracticeMode.descubrimiento,
    this.nivelMax = 2,
    this.onlyBarre = false,
    this.secondsPerChord = 8,
  });

  final PracticeInstrument instrument;
  final PracticeMode mode;

  /// Tope del dial de dificultad (1..[ChordService.nivelesDificultad]). Es
  /// cumulativo: se practican todos los acordes hasta esa dificultad.
  final int nivelMax;

  /// Solo guitarra: limita a acordes con alguna posición de cejilla.
  final bool onlyBarre;

  /// Solo contrarreloj: segundos disponibles por acorde.
  final int secondsPerChord;

  PracticeSettings copyWith({
    PracticeInstrument? instrument,
    PracticeMode? mode,
    int? nivelMax,
    bool? onlyBarre,
    int? secondsPerChord,
  }) {
    return PracticeSettings(
      instrument: instrument ?? this.instrument,
      mode: mode ?? this.mode,
      nivelMax: nivelMax ?? this.nivelMax,
      onlyBarre: onlyBarre ?? this.onlyBarre,
      secondsPerChord: secondsPerChord ?? this.secondsPerChord,
    );
  }
}
