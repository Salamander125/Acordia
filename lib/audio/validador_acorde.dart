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
/// Ese mínimo por nota **se adapta al número de notas**, que es la clave para
/// que los acordes gordos se reconozcan igual de bien. La energía total suma 1 y
/// se reparte entre las notas: 3 notas ≈ 0,33 cada una, pero una trecena de 6
/// notas ≈ 0,16 cada una. Con un listón fijo, a los acordes grandes se les caía
/// la nota más floja por debajo y no colaban aunque estuvieran bien tocados. Por
/// eso el mínimo es una fracción de lo que le toca de media a cada nota
/// (`enFoco / nº de notas`), con un suelo absoluto bajito para que el ruido o el
/// silencio no se cuelen.
///
/// Dart puro, sin dependencias ni interfaz: fácil de probar y de reutilizar en
/// cualquier modo (Precisión, Muerte súbita, Progresión…).
library;

import 'dart:math' as math;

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
    this.umbralFoco = 0.6,
    this.ratioNota = 0.3,
    this.umbralNota = 0.02,
  });

  /// Energía mínima concentrada en las notas del acorde para aceptarlo.
  final double umbralFoco;

  /// Fracción de la energía media por nota (`enFoco / nº notas`) que debe tener
  /// la nota más floja. Con 0.4, cada nota tiene que sonar al menos al 40% de su
  /// parte justa; una que falta (energía ~0) no llega y el acorde no cuela.
  final double ratioNota;

  /// Suelo absoluto del mínimo por nota: por debajo de esto no se da por
  /// presente ninguna nota, pase lo que pase, para que el ruido no cuele.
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
    // El mínimo por nota se adapta al tamaño del acorde: una fracción de lo que
    // le toca de media a cada nota, con un suelo absoluto por si acaso.
    final minimoNota = math.max(umbralNota, ratioNota * enFoco / notas.length);
    final coincide = enFoco >= umbralFoco && peor >= minimoNota;
    return ResultadoAcorde(enFoco: enFoco, peorNota: peor, coincide: coincide);
  }
}
