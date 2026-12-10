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
    'Descubrimiento',
    'Explora los acordes y cómo se tocan, a tu ritmo.',
  ),

  /// Cuenta atrás por acorde; al agotarse el tiempo, pasa al siguiente.
  contrarreloj(
    'Contrarreloj',
    'Tienes un tiempo para colocar cada acorde antes de pasar al siguiente.',
  ),

  /// Te quedas en el acorde hasta confirmar que lo has tocado.
  hastaAcertar(
    'Hasta acertar',
    'No pasas al siguiente hasta dar el acorde por tocado.',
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
    this.categories = ChordCategoryInfo.defaults,
    this.onlyBarre = false,
    this.secondsPerChord = 8,
  });

  final PracticeInstrument instrument;
  final PracticeMode mode;
  final Set<ChordCategory> categories;

  /// Solo guitarra: limita a acordes con alguna posición de cejilla.
  final bool onlyBarre;

  /// Solo contrarreloj: segundos disponibles por acorde.
  final int secondsPerChord;

  PracticeSettings copyWith({
    PracticeInstrument? instrument,
    PracticeMode? mode,
    Set<ChordCategory>? categories,
    bool? onlyBarre,
    int? secondsPerChord,
  }) {
    return PracticeSettings(
      instrument: instrument ?? this.instrument,
      mode: mode ?? this.mode,
      categories: categories ?? this.categories,
      onlyBarre: onlyBarre ?? this.onlyBarre,
      secondsPerChord: secondsPerChord ?? this.secondsPerChord,
    );
  }
}
