/// De dónde salen los retos y en qué orden (Árbol 5: el `GeneradorDeRetos` del
/// plan). Hoy es un acorde al azar del repertorio filtrado, distinto del
/// actual; vive aparte de la pantalla para que el día que los puntos débiles
/// (Árbol 11) deban sesgar la bolsa, sea esta la única pieza que cambie.
library;

import 'dart:math';

import 'chord_service.dart';

class GeneradorDeRetos {
  /// [pool] no se copia: se baraja en el sitio una sola vez, al construir.
  GeneradorDeRetos(this._pool, {Random? aleatorio}) : _rng = aleatorio ?? Random() {
    _pool.shuffle(_rng);
  }

  final List<CartaJuego> _pool;
  final Random _rng;

  bool get vacio => _pool.isEmpty;
  int get longitud => _pool.length;

  /// El repertorio ya barajado, para quien necesite recorrerlo en orden (el
  /// modo descubrimiento navega por aquí con índice, no al azar).
  List<CartaJuego> get repertorio => List.unmodifiable(_pool);

  CartaJuego en(int indice) => _pool[indice];

  /// Un reto cualquiera del repertorio, para empezar la sesión.
  CartaJuego primero() => _pool[_rng.nextInt(_pool.length)];

  /// Un reto al azar, distinto del actual (si el repertorio da para elegir).
  CartaJuego siguiente(CartaJuego actual) {
    if (_pool.length < 2) return actual;
    var next = actual;
    while (next == actual) {
      next = _pool[_rng.nextInt(_pool.length)];
    }
    return next;
  }

  /// Las plantillas de los demás retos en juego: el objetivo tiene que
  /// puntuar más que todas ellas para darse por bueno. Se excluyen las formas
  /// con el mismo nombre: son el mismo acorde, no un rival.
  List<List<double>> rivalesDe(CartaJuego carta) => [
        for (final c in _pool)
          if (c.nombre != carta.nombre) c.plantilla,
      ];
}
