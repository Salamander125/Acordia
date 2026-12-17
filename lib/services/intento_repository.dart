import '../data/daos/intentos_dao.dart';
import '../data/db/app_database.dart';
import '../models/intento.dart';

/// Fachada de escritura sobre la tabla `intentos` (Árbol 4). Es lo que
/// [SesionDePractica] usa para registrar cada reto resuelto, sin que la
/// sesión tenga que saber nada de `drift`.
class IntentoRepository {
  IntentoRepository({IntentosDao? dao}) : _dao = dao ?? IntentosDao(AppDatabase.instance);

  final IntentosDao _dao;

  /// Dispara la escritura sin esperarla: a la sesión de práctica no le
  /// interesa el resultado, y esperar aquí metería el disco en mitad del
  /// bucle de juego.
  void registrar(Intento intento) {
    _dao.registrar(intento);
  }

  Future<List<Intento>> obtenerTodos() => _dao.obtenerTodos();
}
