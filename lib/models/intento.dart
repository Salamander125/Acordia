import 'practice.dart';

/// Un intento resuelto en un modo de juego: qué se pidió, con qué
/// instrumento y modo, cuánto costó y si valió (Árbol 4/5). Objeto de valor
/// puro -nada de `drift` aquí-, lo que escribe [SesionDePractica] y lo que
/// lee la Sección D (Árbol 11) a través del repositorio.
class Intento {
  const Intento({
    required this.acorde,
    required this.instrumento,
    required this.modo,
    required this.acertado,
    required this.calidad,
    required this.duracion,
    required this.en,
  });

  final String acorde;
  final PracticeInstrument instrumento;
  final PracticeMode modo;
  final bool acertado;
  final double calidad;
  final Duration duracion;
  final DateTime en;
}
