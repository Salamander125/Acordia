import 'dart:math';

/// Lo que acaba de pasar en la práctica y merece un comentario.
enum QuipSituation {
  /// Primer acorde de la sesión.
  arranque(QuipMood.anima),

  /// Resuelto en menos de segundo y medio.
  relampago(QuipMood.celebra),

  /// Resuelto rápido (menos de tres segundos).
  rapido(QuipMood.celebra),

  /// Resuelto sin más.
  bien(QuipMood.anima),

  /// Ha costado lo suyo.
  lento(QuipMood.pica),

  /// Se agotó el tiempo en contrarreloj.
  agotado(QuipMood.pica),

  /// Racha de varios seguidos. Usa `{n}`.
  racha(QuipMood.celebra),

  /// Se acabó una racha que iba bien.
  rachaRota(QuipMood.pica),

  /// Rápido justo después de uno malo.
  remontada(QuipMood.celebra),

  /// Múltiplo redondo de acordes hechos. Usa `{n}`.
  hito(QuipMood.celebra),

  /// Sesión muy larga.
  maraton(QuipMood.celebra),

  /// El acorde que toca lleva cejilla.
  cejilla(QuipMood.anima),

  /// El acorde que toca es de los raros.
  raro(QuipMood.info),

  /// El acorde que toca es abierto y fácil.
  abierto(QuipMood.anima),

  /// Vuelve a salir el mismo acorde. Usa `{acorde}`.
  repetido(QuipMood.pica);

  const QuipSituation(this.mood);

  /// El tono del comentario, que decide de qué color sale en pantalla.
  final QuipMood mood;
}

/// El tono de un comentario.
enum QuipMood { celebra, anima, pica, info }

/// Un comentario ya listo para enseñar.
class Quip {
  const Quip(this.text, this.mood);
  final String text;
  final QuipMood mood;
}

/// El repertorio de comentarios que suelta la app durante la práctica.
///
/// Un [QuipBook] recuerda los últimos que ha dicho para no repetirse, así que
/// conviene tener uno por sesión de práctica y pedirle frases con [pick].
/// Las frases admiten `{n}` (un número) y `{acorde}` (el nombre del acorde).
class QuipBook {
  QuipBook({Random? random}) : _random = random ?? Random();

  final Random _random;

  /// Las últimas frases dichas, para no soltar dos veces seguidas la misma.
  final List<String> _recent = [];
  static const int _memory = 14;

  static const Map<QuipSituation, List<String>> bank = {
    QuipSituation.arranque: [
      'Vamos allá. Dedos listos.',
      'A ver qué tal andamos hoy.',
      'Empezamos. Sin prisa, pero sin pausa.',
      'Que suene.',
      'Primer acorde. Tú puedes.',
      'Venga, a calentar.',
    ],
    QuipSituation.relampago: [
      '¡Eso ha sido instantáneo!',
      'Ni lo has pensado.',
      '¿Pero tú ya te lo sabías?',
      '¡Relámpago!',
      'Madre mía, qué velocidad.',
      'Eso ha sido puro reflejo.',
      'La mano va sola.',
    ],
    QuipSituation.rapido: [
      '¡Rapidísimo!',
      'Así se hace.',
      'Qué soltura.',
      'Sin titubear.',
      'Eso va solo.',
      'Dedos engrasados.',
      'Limpio.',
    ],
    QuipSituation.bien: [
      'Ahí está.',
      'Bien.',
      'Vamos bien.',
      'Sigue así.',
      'Correcto.',
      'Ese cae.',
    ],
    QuipSituation.lento: [
      '¿Te has quedado pensando?',
      'Ese te ha costado, ¿eh?',
      'Lento pero seguro.',
      'Tranquilo, no hay prisa... bueno, un poco sí.',
      '¿Le estabas buscando el sentido?',
      'Ese se ha hecho de rogar.',
    ],
    QuipSituation.agotado: [
      'Se acabó el tiempo.',
      'Ese se te ha escapado.',
      'El reloj no perdona.',
      '¡Que se va! ¡Que se fue!',
      'Ese no ha llegado a sonar.',
      'Nada, otra vez será.',
    ],
    QuipSituation.racha: [
      '¡{n} seguidos!',
      'Racha de {n}. Ni se te ocurra fallar ahora.',
      '{n} del tirón. Esto va en serio.',
      'Llevas {n} seguidos, ojo.',
      '{n} clavados.',
      'Racha de {n}. Que no decaiga.',
    ],
    QuipSituation.rachaRota: [
      'Adiós a la racha.',
      'Ahí se rompió.',
      'Todo lo bueno se acaba.',
      'Se cortó el rollo.',
      'Volvemos a empezar la cuenta.',
    ],
    QuipSituation.remontada: [
      '¡Así se responde!',
      'Eso es levantarse.',
      'Te ha picado el anterior, ¿eh?',
      'Vuelta a la carga.',
      'Buena reacción.',
    ],
    QuipSituation.hito: [
      '¡{n} acordes! Esto ya es una sesión en condiciones.',
      'Llevas {n}. Buen ritmo.',
      '{n} acordes a la espalda.',
      'Ya van {n}. La mano lo nota, ¿no?',
      '{n}. Ahí se ve el trabajo.',
    ],
    QuipSituation.maraton: [
      'Esto ya es un maratón.',
      '¿No te duelen los dedos?',
      'Llevas un buen rato. Respeto.',
      'Esto es una sesión de las largas.',
    ],
    QuipSituation.cejilla: [
      'Cejilla. Aprieta con el hueso, no con la yema.',
      'Esta lleva ceja. Ánimo.',
      'La ceja no se negocia.',
      'Índice al ataque.',
      'Esta pide fuerza.',
    ],
    QuipSituation.raro: [
      'Este es de los raros.',
      'Uy, qué acorde más exótico.',
      'Este no sale en las canciones de fogata.',
      'Esto ya es jazz.',
      'Este te hace pensar.',
    ],
    QuipSituation.abierto: [
      'Este es regalado.',
      'Acorde abierto, a disfrutar.',
      'De los fáciles.',
      'Este sale solo.',
    ],
    QuipSituation.repetido: [
      'Otra vez este. El azar es así.',
      'Tú otra vez, {acorde}.',
      'Repetimos. Ahora más rápido.',
      'Mira quién ha vuelto.',
    ],
  };

  /// Devuelve un comentario para [situation], evitando los últimos dichos.
  ///
  /// [n] rellena `{n}` y [chord] rellena `{acorde}`.
  Quip pick(QuipSituation situation, {int? n, String? chord}) {
    final options = bank[situation]!;
    final fresh = options.where((o) => !_recent.contains(o)).toList();
    final pool = fresh.isEmpty ? options : fresh;
    final raw = pool[_random.nextInt(pool.length)];

    _recent.add(raw);
    while (_recent.length > _memory) {
      _recent.removeAt(0);
    }

    var text = raw;
    if (n != null) text = text.replaceAll('{n}', '$n');
    if (chord != null) text = text.replaceAll('{acorde}', chord);
    return Quip(text, situation.mood);
  }
}
