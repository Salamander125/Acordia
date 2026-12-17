import '../data/daos/afinaciones_dao.dart';
import '../data/db/app_database.dart';
import '../models/afinacion.dart';

/// Persistencia de las afinaciones del afinador (Árbol 4: tablas
/// `afinaciones_mias` y `acceso_rapido` sobre `drift`). Guarda dos cosas:
///
///  - **Las mías**: las afinaciones que crea la persona (con su id propio).
///  - **El acceso rápido**: qué afinaciones están "a mano" en el afinador, como
///    una lista ordenada de claves ([Afinacion.clave]). Mezcla presets y mías.
///
/// La migración desde `SharedPreferences` corre sola, una vez, al crear la
/// BDD -ver `AppDatabase._migrarAfinaciones`-.
class AfinacionRepository {
  AfinacionRepository({AfinacionesDao? dao})
      : _dao = dao ?? AfinacionesDao(AppDatabase.instance);

  final AfinacionesDao _dao;

  /// El acceso rápido de fábrica: las cinco de toda la vida.
  static const _rapidasPorDefecto = [
    'Estándar',
    'Drop D',
    'Open G',
    'Open D',
    'DADGAD',
  ];

  List<Afinacion> _mias = [];
  List<String> _clavesRapidas = [];

  /// Las afinaciones creadas por la persona.
  List<Afinacion> get mias => List.unmodifiable(_mias);

  /// Toda la biblioteca disponible: los presets de fábrica y luego las mías.
  List<Afinacion> get biblioteca => [...afinacionesGuitarra, ..._mias];

  /// Las afinaciones que están "a mano", en orden. Resuelve cada clave contra
  /// la biblioteca y se salta las que ya no existan.
  List<Afinacion> get rapidas {
    final out = <Afinacion>[];
    for (final c in _clavesRapidas) {
      final a = _porClave(c);
      if (a != null) out.add(a);
    }
    return out;
  }

  Afinacion? _porClave(String clave) {
    for (final a in biblioteca) {
      if (a.clave == clave) return a;
    }
    return null;
  }

  List<String> get _clavesPorDefecto => [
        for (final nombre in _rapidasPorDefecto)
          'preset:$nombre',
      ];

  Future<void> load() async {
    _mias = await _dao.obtenerMias();
    _clavesRapidas = await _dao.obtenerClavesRapidas();
    if (_clavesRapidas.isEmpty) _clavesRapidas = _clavesPorDefecto;

    // Limpia claves huérfanas (una mía borrada, un preset renombrado) y nunca
    // deja el acceso rápido vacío.
    final limpias = _clavesRapidas.where((c) => _porClave(c) != null).toList();
    _clavesRapidas = limpias.isEmpty ? _clavesPorDefecto : limpias;
  }

  /// Crea o actualiza una afinación mía (por id). Una nueva entra también en el
  /// acceso rápido, que es donde la persona espera encontrarla al crearla.
  Future<void> guardarMia(Afinacion afinacion) async {
    assert(afinacion.esMia, 'guardarMia necesita una afinación con id');
    await _dao.guardarMia(afinacion);
    final i = _mias.indexWhere((a) => a.id == afinacion.id);
    if (i == -1) {
      _mias.add(afinacion);
      if (!_clavesRapidas.contains(afinacion.clave)) {
        _clavesRapidas.add(afinacion.clave);
        await _dao.fijarClavesRapidas(_clavesRapidas);
      }
    } else {
      _mias[i] = afinacion;
    }
  }

  /// Borra una afinación mía y la quita del acceso rápido si estaba.
  Future<void> borrarMia(String id) async {
    await _dao.borrarMia(id);
    _mias.removeWhere((a) => a.id == id);
    _clavesRapidas.remove('custom:$id');
    if (_clavesRapidas.isEmpty) _clavesRapidas = _clavesPorDefecto;
    await _dao.fijarClavesRapidas(_clavesRapidas);
  }

  /// Fija qué afinaciones están "a mano", en el orden dado. Si llega vacío, se
  /// vuelve al acceso rápido de fábrica para no dejar el afinador sin nada.
  Future<void> fijarRapidas(List<Afinacion> afinaciones) async {
    final claves = afinaciones.map((a) => a.clave).toList();
    _clavesRapidas = claves.isEmpty ? _clavesPorDefecto : claves;
    await _dao.fijarClavesRapidas(_clavesRapidas);
  }

  bool estaEnRapidas(Afinacion a) => _clavesRapidas.contains(a.clave);
}
