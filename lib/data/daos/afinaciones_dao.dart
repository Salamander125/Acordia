import 'package:drift/drift.dart';

import '../../models/afinacion.dart';
import '../db/app_database.dart';
import '../db/tables/afinaciones.dart';

part 'afinaciones_dao.g.dart';

/// Única puerta SQL a `afinaciones_mias` y `acceso_rapido`. Dos tablas, pero
/// de la misma pieza de dominio (el afinador), así que comparten DAO; cada
/// método sigue tocando una sola tabla.
@DriftAccessor(tables: [AfinacionesMias, AccesoRapido])
class AfinacionesDao extends DatabaseAccessor<AppDatabase>
    with _$AfinacionesDaoMixin {
  AfinacionesDao(super.db);

  Future<List<Afinacion>> obtenerMias() async {
    final filas = await select(afinacionesMias).get();
    return filas.map(_aModelo).toList();
  }

  Future<void> guardarMia(Afinacion a) {
    assert(a.esMia, 'guardarMia necesita una afinación con id');
    return into(afinacionesMias).insertOnConflictUpdate(
      AfinacionesMiasCompanion.insert(
        id: a.id!,
        nombre: a.nombre,
        cuerdas: a.cuerdas.join(','),
      ),
    );
  }

  Future<void> borrarMia(String id) =>
      (delete(afinacionesMias)..where((t) => t.id.equals(id))).go();

  /// El acceso rápido en orden. Devuelve solo las claves: resolverlas contra
  /// la biblioteca (presets + mías) sigue siendo trabajo del repositorio.
  Future<List<String>> obtenerClavesRapidas() async {
    final filas = await (select(accesoRapido)
          ..orderBy([(t) => OrderingTerm.asc(t.posicion)]))
        .get();
    return filas.map((f) => f.clave).toList();
  }

  /// Sustituye el acceso rápido entero por la lista dada, en ese orden.
  Future<void> fijarClavesRapidas(List<String> claves) => transaction(() async {
        await delete(accesoRapido).go();
        for (var i = 0; i < claves.length; i++) {
          await into(accesoRapido).insert(
            AccesoRapidoCompanion.insert(clave: claves[i], posicion: i),
          );
        }
      });

  Afinacion _aModelo(AfinacionMiaRow fila) => Afinacion(
        fila.nombre,
        [for (final c in fila.cuerdas.split(',')) int.parse(c)],
        id: fila.id,
      );
}
