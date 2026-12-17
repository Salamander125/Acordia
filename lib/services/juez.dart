/// Si la respuesta vale y con qué calidad (Árbol 5: el `Juez` del plan).
library;

/// El veredicto de un intento. La calidad (0..1) decide cuánto se celebra: un
/// acierto relámpago no es lo mismo que uno que ha costado media vida, aunque
/// los dos cuenten como acierto.
class Veredicto {
  const Veredicto({required this.acertado, required this.calidad});

  final bool acertado;
  final double calidad;

  /// Se agotó el tiempo: nunca hay acierto. La calidad se deja a 0.4 porque la
  /// usa la sesión para elegir la intensidad del golpe háptico y del destello,
  /// que para un fallo es siempre la misma, nunca fuerte ni casi nula.
  static const agotado = Veredicto(acertado: false, calidad: 0.4);
}

/// Juzga un intento según cuánto se ha tardado en darlo. Antes este cálculo
/// vivía a mano dentro de la pantalla de práctica; ahora es una pieza propia,
/// igual de válida la confirme el botón o el micrófono.
class Juez {
  const Juez();

  Veredicto juzgar(Duration tiempoTranscurrido) {
    final s = tiempoTranscurrido.inMilliseconds / 1000.0;
    final calidad = s < 1.5
        ? 1.0
        : s < 3
            ? 0.78
            : s < 8
                ? 0.52
                : 0.32;
    return Veredicto(acertado: true, calidad: calidad);
  }
}
