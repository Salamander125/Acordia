import 'package:drift/drift.dart';

import '../../models/song.dart';
import '../db/app_database.dart';
import '../db/tables/canciones.dart';

part 'canciones_dao.g.dart';

/// Única puerta SQL a la tabla `canciones`. Solo consultas de una tabla: el
/// repositorio de más arriba es quien decide cuándo tocarla.
@DriftAccessor(tables: [Canciones])
class CancionesDao extends DatabaseAccessor<AppDatabase>
    with _$CancionesDaoMixin {
  CancionesDao(super.db);

  Future<List<Song>> obtenerTodas() async {
    final filas = await select(canciones).get();
    return filas.map(_aModelo).toList();
  }

  Future<void> insertarOActualizar(Song song) => into(canciones).insertOnConflictUpdate(
        CancionesCompanion.insert(
          id: song.id,
          title: song.title,
          artist: Value(song.artist),
          youtubeUrl: Value(song.youtubeUrl),
          tabUrl: Value(song.tabUrl),
          notes: Value(song.notes),
          audioPath: Value(song.audioPath),
          createdAtUtcMs: song.createdAt.toUtc().millisecondsSinceEpoch,
        ),
      );

  Future<void> borrar(String id) =>
      (delete(canciones)..where((c) => c.id.equals(id))).go();

  Song _aModelo(CancionRow fila) => Song(
        id: fila.id,
        title: fila.title,
        artist: fila.artist,
        youtubeUrl: fila.youtubeUrl,
        tabUrl: fila.tabUrl,
        notes: fila.notes,
        audioPath: fila.audioPath,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(fila.createdAtUtcMs, isUtc: true)
                .toLocal(),
      );
}
