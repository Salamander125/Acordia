import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/afinacion.dart';

/// Persistencia de las afinaciones del afinador, al mismo estilo que
/// [SongRepository]: todo en [SharedPreferences] como JSON. Guarda dos cosas:
///
///  - **Las mías**: las afinaciones que crea la persona (con su id propio).
///  - **El acceso rápido**: qué afinaciones están "a mano" en el afinador, como
///    una lista ordenada de claves ([Afinacion.clave]). Mezcla presets y mías.
///
/// Es de sobra para un uso personal. Si algún día crece, se migra a una base de
/// datos (sqflite / drift) sin tocar la UI (Árbol 4).
class AfinacionRepository {
  static const _keyCustom = 'acordia_afinaciones_custom_v1';
  static const _keyRapidas = 'acordia_afinaciones_rapidas_v1';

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
    final prefs = await SharedPreferences.getInstance();

    final rawCustom = prefs.getString(_keyCustom);
    if (rawCustom == null || rawCustom.isEmpty) {
      _mias = [];
    } else {
      try {
        final decoded = jsonDecode(rawCustom) as List<dynamic>;
        _mias = decoded
            .map((e) => Afinacion.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _mias = [];
      }
    }

    final rawRapidas = prefs.getString(_keyRapidas);
    if (rawRapidas == null || rawRapidas.isEmpty) {
      _clavesRapidas = _clavesPorDefecto;
    } else {
      try {
        final decoded = jsonDecode(rawRapidas) as List<dynamic>;
        _clavesRapidas = decoded.map((e) => e as String).toList();
      } catch (_) {
        _clavesRapidas = _clavesPorDefecto;
      }
    }

    // Limpia claves huérfanas (una mía borrada, un preset renombrado) y nunca
    // deja el acceso rápido vacío.
    _clavesRapidas = _clavesRapidas.where((c) => _porClave(c) != null).toList();
    if (_clavesRapidas.isEmpty) _clavesRapidas = _clavesPorDefecto;
  }

  Future<void> _persistMias() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _keyCustom, jsonEncode(_mias.map((a) => a.toJson()).toList()));
  }

  Future<void> _persistRapidas() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyRapidas, jsonEncode(_clavesRapidas));
  }

  /// Crea o actualiza una afinación mía (por id). Una nueva entra también en el
  /// acceso rápido, que es donde la persona espera encontrarla al crearla.
  Future<void> guardarMia(Afinacion afinacion) async {
    assert(afinacion.esMia, 'guardarMia necesita una afinación con id');
    final i = _mias.indexWhere((a) => a.id == afinacion.id);
    if (i == -1) {
      _mias.add(afinacion);
      if (!_clavesRapidas.contains(afinacion.clave)) {
        _clavesRapidas.add(afinacion.clave);
      }
    } else {
      _mias[i] = afinacion;
    }
    await _persistMias();
    await _persistRapidas();
  }

  /// Borra una afinación mía y la quita del acceso rápido si estaba.
  Future<void> borrarMia(String id) async {
    _mias.removeWhere((a) => a.id == id);
    _clavesRapidas.remove('custom:$id');
    if (_clavesRapidas.isEmpty) _clavesRapidas = _clavesPorDefecto;
    await _persistMias();
    await _persistRapidas();
  }

  /// Fija qué afinaciones están "a mano", en el orden dado. Si llega vacío, se
  /// vuelve al acceso rápido de fábrica para no dejar el afinador sin nada.
  Future<void> fijarRapidas(List<Afinacion> afinaciones) async {
    final claves = afinaciones.map((a) => a.clave).toList();
    _clavesRapidas = claves.isEmpty ? _clavesPorDefecto : claves;
    await _persistRapidas();
  }

  bool estaEnRapidas(Afinacion a) => _clavesRapidas.contains(a.clave);
}
