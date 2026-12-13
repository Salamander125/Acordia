/// Valida si lo que suena es el acorde que hemos pedido.
///
/// La idea que hace esto asumible: **verificamos, no reconocemos**. El juego ya
/// sabe qué acorde ha pedido —y con el repertorio curado, hasta las notas MIDI
/// exactas del voicing—, así que no hace falta adivinar un acorde cualquiera
/// (muy difícil): basta comprobar que lo que suena **se parece** a ESE.
///
/// El método (Plan A, estilo Fujishima) es **template matching**: se construye
/// la *plantilla de croma esperada* del voicing, modelando los **armónicos** de
/// cada cuerda (el 3er armónico cae en la quinta, el 5º en la tercera…), y se
/// compara con el croma que suena por **similitud coseno**. Un solo número, un
/// solo umbral, robusto a que unas cuerdas suenen más que otras.
///
/// Esto arregla el fallo gordo del enfoque anterior (dos umbrales duros sobre un
/// croma sin modelar armónicos): como la plantilla ya *espera* la energía que
/// los sobretonos dejan en la quinta o la tercera, un acorde bien tocado
/// correlaciona alto en vez de caerse por "energía fuera del acorde".
///
/// Dart puro, sin dependencias ni interfaz: fácil de probar y reutilizar.
library;

import 'dart:math' as math;

double _log2(double x) => math.log(x) / math.ln2;

/// Plantilla de croma (12 valores, clase 0 = C) esperada para un conjunto de
/// notas [midi], modelando los primeros [armonicos] de cada una con un
/// [decaimiento] por armónico. Devuelve el vector **normalizado** (norma 1).
///
/// Los armónicos h = 1, 2, 3… de una nota caen, en clases de altura, en:
/// la propia nota (h1, h2, h4), la quinta (h3, h6), la tercera mayor (h5) y
/// **la séptima menor (h7)**. Por eso un croma real reparte energía ahí aunque
/// solo toques la fundamental, y la plantilla lo refleja.
///
/// Modelar hasta el 8º armónico no es un capricho: con solo 6, la plantilla de
/// un acorde mayor **no esperaba la séptima menor** que toda cuerda produce, y
/// el banco de pruebas enseñaba a Sol puntuando más alto contra la plantilla de
/// Sol7 que contra la suya. Al esperar *un poco* de séptima, un mayor encaja en
/// su plantilla y deja de parecer un acorde de séptima.
List<double> plantillaArmonica(
  List<int> midi, {
  int armonicos = 8,
  double decaimiento = 0.70,
}) {
  final t = List<double>.filled(12, 0);
  for (final m in midi) {
    var w = 1.0;
    for (var h = 1; h <= armonicos; h++) {
      final pc = (m + (12 * _log2(h.toDouble())).round()) % 12;
      t[(pc % 12 + 12) % 12] += w;
      w *= decaimiento;
    }
  }
  return _normalizar(t);
}

/// Plantilla a partir de clases de altura (sin octava): útil cuando solo
/// tenemos las notas del acorde. Las coloca en una octava media y modela sus
/// armónicos igual que [plantillaArmonica].
List<double> plantillaDeClases(List<int> clases) =>
    plantillaArmonica([for (final c in clases) 48 + (c % 12)]);

List<double> _normalizar(List<double> v) {
  var sum = 0.0;
  for (final x in v) {
    sum += x * x;
  }
  final norma = math.sqrt(sum);
  if (norma <= 0) return v;
  return [for (final x in v) x / norma];
}

/// Resultado de evaluar una ventana de audio contra la plantilla de un acorde.
class ResultadoAcorde {
  const ResultadoAcorde({
    required this.parecido,
    required this.coincide,
    this.inmediato = false,
    this.mejorRival = 0,
    this.quienRival,
  });

  /// Parecido (0..1) entre lo que suena y la plantilla del acorde (coseno).
  final double parecido;

  /// `true` si el parecido supera el umbral y damos el acorde por tocado.
  final bool coincide;

  /// `true` si el parecido es tan claro que no hace falta esperar a confirmar
  /// con más fotogramas: se acepta ya.
  final bool inmediato;

  /// Mejor parecido conseguido por un acorde **rival** del repertorio en juego.
  /// Si este sube por encima del propio, lo que suena es otro acorde.
  final double mejorRival;

  /// Nombre, si se dio, del rival que mejor puntúa. Solo para depurar.
  final String? quienRival;
}

class ValidadorAcorde {
  const ValidadorAcorde({
    this.umbralParecido = 0.80,
    this.umbralInmediato = 0.90,
  });

  /// Parecido mínimo (coseno, 0..1) para aceptar el acorde. Con la regla de
  /// rivales, su trabajo ya no es distinguir un acorde de otro —de eso se
  /// encargan los rivales— sino distinguir "esto es un acorde" de "esto es
  /// ruido", así que puede ser generoso.
  final double umbralParecido;

  /// Parecido a partir del cual la cosa está tan clara que se acepta con un solo
  /// fotograma, sin esperar confirmación.
  ///
  /// Es la mitad rápida del **umbral de dos niveles**: si suena claramente bien
  /// se acepta al instante; si está justito ([umbralParecido]) se exige la racha
  /// de fotogramas habitual. Así se recorta la latencia de los casos limpios sin
  /// abrirle la puerta a los sucios.
  final double umbralInmediato;

  /// Evalúa un [chroma] (12 valores, clase 0 = C) contra la [plantilla]
  /// esperada del acorde (12 valores). Ambos se tratan como vectores y se
  /// compara su dirección (coseno): da igual el volumen, importa el reparto.
  ///
  /// [rivales] son las plantillas de los **otros** acordes en juego. Si se dan,
  /// no basta con pasar el umbral: el acorde pedido tiene que puntuar **más que
  /// todos ellos**.
  ///
  /// Esto es lo que arregla los pares que comparten casi todas las cuerdas. El
  /// banco de pruebas lo deja claro: tocando La, la plantilla de La menor saca
  /// 0.896 —por encima de cualquier umbral razonable—, pero la de La saca 0.985.
  /// Comparando con los rivales, lo que suena se le adjudica al que más se le
  /// parece, que es justo la pregunta correcta.
  ResultadoAcorde evaluar(
    List<double> chroma,
    List<double> plantilla, {
    List<List<double>> rivales = const [],
    List<String>? nombresRivales,
  }) {
    if (plantilla.length != 12 || chroma.length != 12) {
      return const ResultadoAcorde(parecido: 0, coincide: false);
    }
    final sim = _coseno(chroma, plantilla);

    var mejorRival = 0.0;
    String? quien;
    for (var i = 0; i < rivales.length; i++) {
      if (rivales[i].length != 12) continue;
      final p = _coseno(chroma, rivales[i]);
      if (p > mejorRival) {
        mejorRival = p;
        quien = (nombresRivales != null && i < nombresRivales.length)
            ? nombresRivales[i]
            : null;
      }
    }

    final gana = sim > mejorRival;
    return ResultadoAcorde(
      parecido: sim,
      coincide: sim >= umbralParecido && gana,
      inmediato: sim >= umbralInmediato && gana,
      mejorRival: mejorRival,
      quienRival: quien,
    );
  }

  static double _coseno(List<double> a, List<double> b) {
    var punto = 0.0, na = 0.0, nb = 0.0;
    for (var i = 0; i < 12; i++) {
      punto += a[i] * b[i];
      na += a[i] * a[i];
      nb += b[i] * b[i];
    }
    if (na <= 0 || nb <= 0) return 0;
    return punto / (math.sqrt(na) * math.sqrt(nb));
  }
}
