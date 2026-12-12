/// Valida si lo que suena es el acorde que hemos pedido.
///
/// La idea que hace esto asumible: **verificamos, no reconocemos**. El
/// entrenador ya sabe qué acorde ha pedido, así que no hace falta adivinar un
/// acorde cualquiera (muy difícil), solo comprobar que suena ESE. Las notas que
/// deberían sonar las da el modelo (`Chord.notePitchClasses`), y el cromagrama
/// (ver [Cromagrama]) dice cuánta energía hay en cada clase de altura.
///
/// Dos condiciones para dar un acorde por bueno:
///  1. La mayor parte de la energía cae en las notas del acorde ("en foco").
///  2. CADA nota del acorde está presente de verdad (la más floja supera un
///     mínimo): así un acorde al que le falta la tercera no cuela.
///
/// Dart puro, sin dependencias ni interfaz: fácil de probar y de reutilizar en
/// cualquier modo (Precisión, Muerte súbita, Progresión…).
library;

/// Resultado de evaluar una ventana de audio contra un acorde objetivo.
class ResultadoAcorde {
  const ResultadoAcorde({
    required this.enFoco,
    required this.peorNota,
    required this.coincide,
  });

  /// Fracción de la energía (0..1) que cae en las notas del acorde.
  final double enFoco;

  /// Energía (0..1) de la nota del acorde que menos suena. Si es baja, falta
  /// alguna nota.
  final double peorNota;

  /// Si se cumplen las dos condiciones y damos el acorde por bien tocado.
  final bool coincide;
}

class ValidadorAcorde {
  const ValidadorAcorde({
    this.umbralFoco = 0.72,
    this.umbralNota = 0.05,
  });

  /// Energía mínima concentrada en las notas del acorde para aceptarlo.
  final double umbralFoco;

  /// Energía mínima que debe tener cada nota del acorde por separado.
  final double umbralNota;

  /// Evalúa un [chroma] (12 valores normalizados a suma 1, clase 0 = C) contra
  /// las clases de altura [notas] del acorde objetivo (0-11).
  ResultadoAcorde evaluar(List<double> chroma, List<int> notas) {
    if (notas.isEmpty) {
      return const ResultadoAcorde(enFoco: 0, peorNota: 0, coincide: false);
    }
    var enFoco = 0.0;
    var peor = double.infinity;
    for (final pc in notas) {
      final e = chroma[pc % 12];
      enFoco += e;
      if (e < peor) peor = e;
    }
    final coincide = enFoco >= umbralFoco && peor >= umbralNota;
    return ResultadoAcorde(enFoco: enFoco, peorNota: peor, coincide: coincide);
  }
}
