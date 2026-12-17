import 'package:drift/drift.dart';

import '../../models/intento.dart';
import '../../models/practice.dart';
import '../db/app_database.dart';
import '../db/tables/intentos.dart';

part 'intentos_dao.g.dart';

/// Única puerta SQL a la tabla `intentos`, el corazón del Árbol 4. El Árbol
/// 11 (progreso, puntos débiles) añadirá aquí sus consultas de agregación;
/// hoy solo hace falta escribir y leer en bruto.
@DriftAccessor(tables: [Intentos])
class IntentosDao extends DatabaseAccessor<AppDatabase> with _$IntentosDaoMixin {
  IntentosDao(super.db);

  Future<void> registrar(Intento intento) => into(intentos).insert(
        IntentosCompanion.insert(
          acorde: intento.acorde,
          instrumento: intento.instrumento.name,
          modo: intento.modo.name,
          acertado: intento.acertado,
          calidad: intento.calidad,
          duracionMs: intento.duracion.inMilliseconds,
          enUtcMs: intento.en.toUtc().millisecondsSinceEpoch,
        ),
      );

  /// Todo el historial, del más reciente al más antiguo. De sobra para el
  /// volumen de un entrenador personal; si algún día hiciera falta paginar,
  /// se pagina por `en_utc_ms`, nunca con `OFFSET`.
  Future<List<Intento>> obtenerTodos() async {
    final filas = await (select(intentos)
          ..orderBy([(t) => OrderingTerm.desc(t.enUtcMs)]))
        .get();
    return filas.map(_aModelo).toList();
  }

  Intento _aModelo(IntentoRow fila) => Intento(
        acorde: fila.acorde,
        instrumento: PracticeInstrument.values.byName(fila.instrumento),
        modo: PracticeMode.values.byName(fila.modo),
        acertado: fila.acertado,
        calidad: fila.calidad,
        duracion: Duration(milliseconds: fila.duracionMs),
        en: DateTime.fromMillisecondsSinceEpoch(fila.enUtcMs, isUtc: true)
            .toLocal(),
      );
}
