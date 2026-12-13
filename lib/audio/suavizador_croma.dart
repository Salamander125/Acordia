/// Suavizador de cromagrama: promedia las últimas ventanas para que el parecido
/// deje de bailar de fotograma en fotograma.
///
/// Problema que resuelve: el ataque de la púa es ruido de banda ancha. Justo al
/// rasguear, el espectro está sucio y el parecido sale bajo; va subiendo según la
/// nota se asienta. Eso hacía que acordes bien tocados tardaran segundos en
/// cruzar el umbral. Promediando 2-3 ventanas (que además se solapan) el ruido
/// de cada una se cancela y la armonía real, que se repite, se queda.
///
/// Es una pieza pura (sin audio ni interfaz): entra un cromagrama, sale el
/// promedio de los últimos. Así es fácil de probar.
library;

class SuavizadorCroma {
  SuavizadorCroma({this.ventanas = 3});

  /// Cuántas ventanas se promedian. Con un salto de ~64 ms, 3 ventanas son unos
  /// 190 ms de contexto: suficiente para limpiar y poco para notar retraso.
  final int ventanas;

  final List<List<double>> _historia = [];

  /// Cuántas ventanas hay acumuladas ahora mismo.
  int get acumuladas => _historia.length;

  /// Al cambiar de acorde o al empezar: tira la historia, para que el acorde
  /// anterior no se mezcle con el nuevo.
  void reiniciar() => _historia.clear();

  /// Añade [croma] y devuelve el promedio de las últimas [ventanas].
  List<double> suavizar(List<double> croma) {
    _historia.add(croma);
    if (_historia.length > ventanas) {
      _historia.removeRange(0, _historia.length - ventanas);
    }
    if (_historia.length == 1) return croma;

    final n = croma.length;
    final media = List<double>.filled(n, 0);
    for (final c in _historia) {
      for (var i = 0; i < n; i++) {
        media[i] += c[i];
      }
    }
    for (var i = 0; i < n; i++) {
      media[i] /= _historia.length;
    }
    return media;
  }
}
