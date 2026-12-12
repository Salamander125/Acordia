import 'dart:math' as math;

/// Nombres de nota en cifrado inglés, sin octava ("mi es mi").
const List<String> nombresNota = [
  'C', 'C♯', 'D', 'D♯', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'A♯', 'B',
];

/// Nombre de nota (sin octava) a partir de su número MIDI.
String nombreDeMidi(int midi) => nombresNota[midi % 12];

/// Frecuencia en Hz de un número MIDI (con decimales). Referencia La = 440 Hz.
double hzDeMidiD(double midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

/// Frecuencia en Hz de un número MIDI entero.
double hzDeMidi(int midi) => hzDeMidiD(midi.toDouble());

/// Número MIDI (con decimales) de una frecuencia, para medir la desviación.
double midiDeHz(double hz) => 69 + 12 * (math.log(hz / 440) / math.ln2);

/// Una afinación: su nombre y la nota objetivo (número MIDI) de cada cuerda,
/// ordenadas de la 6ª (la más grave) a la 1ª (la más aguda).
///
/// La estándar es mi-la-re-sol-si-mi, que en MIDI son E2 A2 D3 G3 B3 E4. Se
/// guarda el objetivo con su octava aunque luego solo se muestre la letra:
/// hace falta para saber si estás tocando el mi grave o el agudo.
class Afinacion {
  const Afinacion(this.nombre, this.cuerdas, {this.id, this.familia = 'Otras'});

  final String nombre;
  final List<int> cuerdas;

  /// `null` en los presets de fábrica; un id propio (uuid) en las que crea la
  /// persona y se guardan. Es lo que distingue "las mías" de las de siempre.
  final String? id;

  /// Grupo al que pertenece en la biblioteca (Estándar, Drop, Abiertas…). Solo
  /// se usa para ordenar y agrupar los presets; en las mías da igual.
  final String familia;

  bool get esMia => id != null;

  /// Clave estable para referenciar la afinación sin depender del objeto: los
  /// presets por su nombre, las mías por su id. Así el acceso rápido se guarda
  /// como una lista de claves y sobrevive a reinicios.
  String get clave => id == null ? 'preset:$nombre' : 'custom:$id';

  Afinacion copyWith({String? nombre, List<int>? cuerdas}) => Afinacion(
        nombre ?? this.nombre,
        cuerdas ?? List<int>.from(this.cuerdas),
        id: id,
        familia: familia,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'cuerdas': cuerdas,
      };

  factory Afinacion.fromJson(Map<String, dynamic> json) => Afinacion(
        json['nombre'] as String,
        [for (final c in (json['cuerdas'] as List)) (c as num).toInt()],
        id: json['id'] as String?,
      );

  /// La cuerda cuyo objetivo está más cerca del tono [hz], y cuántos cents te
  /// desvías de ella (positivo = agudo, negativo = grave).
  ///
  /// Es la clave del afinado dirigido: en vez de decir cualquier nota, el
  /// afinador mira a qué cuerda de ESTA afinación te acercas y solo da
  /// "afinado" cuando tocas la que toca, a la altura que toca.
  ({int cuerda, double cents}) cuerdaMasCercana(double hz) {
    final m = midiDeHz(hz);
    var mejor = 0;
    var mejorDif = double.infinity;
    for (var i = 0; i < cuerdas.length; i++) {
      final dif = (m - cuerdas[i]).abs();
      if (dif < mejorDif) {
        mejorDif = dif;
        mejor = i;
      }
    }
    return (cuerda: mejor, cents: (m - cuerdas[mejor]) * 100);
  }

  /// Transpone toda la afinación [semitonos] (negativo = más grave). Con esto
  /// se bajan o suben tonos y medios tonos sobre cualquier afinación base.
  Afinacion transportar(int semitonos, {String? nombre}) => Afinacion(
        nombre ?? this.nombre,
        [for (final c in cuerdas) c + semitonos],
      );
}

/// Texto de una transposición en semitonos: "medio abajo", "1 tono arriba",
/// "1 tono y medio abajo"…
String etiquetaOffset(int semitonos) {
  if (semitonos == 0) return 'original';
  final abs = semitonos.abs();
  final tonos = abs ~/ 2;
  final medio = abs.isOdd;
  final partes = <String>[];
  if (tonos > 0) partes.add('$tonos tono${tonos > 1 ? 's' : ''}');
  if (medio) partes.add('medio');
  return '${partes.join(' y ')} ${semitonos < 0 ? 'abajo' : 'arriba'}';
}

/// La biblioteca de afinaciones de guitarra más populares. MIDI de la 6ª a la
/// 1ª cuerda. Las de "medio tono abajo", "un tono abajo", etc. no se listan
/// aquí: salen de transponer cualquiera de estas.
const List<Afinacion> afinacionesGuitarra = [
  Afinacion('Estándar', [40, 45, 50, 55, 59, 64], familia: 'Estándar'), // EADGBE
  Afinacion('Drop D', [38, 45, 50, 55, 59, 64], familia: 'Drop'), // D A D G B E
  Afinacion('Drop C', [36, 43, 48, 53, 57, 62], familia: 'Drop'), // C G C F A D
  Afinacion('Open G', [38, 43, 50, 55, 59, 62], familia: 'Abiertas'), // DGDGBD
  Afinacion('Open D', [38, 45, 50, 54, 57, 62], familia: 'Abiertas'), // DADF♯AD
  Afinacion('Open E', [40, 47, 52, 56, 59, 64], familia: 'Abiertas'), // EBEG♯BE
  Afinacion('Open C', [36, 43, 48, 55, 60, 64], familia: 'Abiertas'), // CGCGCE
  Afinacion('Open A', [40, 45, 52, 57, 61, 64], familia: 'Abiertas'), // EAEAC♯E
  Afinacion('DADGAD', [38, 45, 50, 55, 57, 62], familia: 'Modales'), // D A D G A D
];

/// El orden en que se muestran las familias en la biblioteca.
const List<String> familiasAfinacion = ['Estándar', 'Drop', 'Abiertas', 'Modales'];
