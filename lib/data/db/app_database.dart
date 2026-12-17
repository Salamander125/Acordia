import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/afinacion.dart';
import '../../models/song.dart';
import 'connection.dart';
import 'tables/afinaciones.dart';
import 'tables/canciones.dart';
import 'tables/intentos.dart';

part 'app_database.g.dart';

/// La BDD del Árbol 4. Es la única puerta a `package:drift` y
/// `package:sqlite3` de todo el proyecto: nada fuera de `lib/data/` debe
/// importar ninguno de los dos. Los DAO y repositorios devuelven siempre
/// objetos de valor propios, nunca una fila de drift.
@DriftDatabase(tables: [Canciones, AfinacionesMias, AccesoRapido, Intentos])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? abrirConexion());

  /// Instancia única y perezosa: no hay contenedor de dependencias en la
  /// app, así que esto hace de él. `NativeDatabase` no abre el fichero hasta
  /// la primera consulta real.
  static final AppDatabase instance = AppDatabase();

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await customStatement(
              'CREATE INDEX idx_intentos_en_utc_ms ON intentos (en_utc_ms);');
          await customStatement(
              'CREATE INDEX idx_intentos_acorde ON intentos (acorde);');
          await _migrarDesdeSharedPreferences();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

  /// Trae lo que ya hubiera en `SharedPreferences` de las versiones
  /// anteriores al Árbol 4. Solo corre una vez, al crear el fichero: una app
  /// nueva no tiene nada que traer y una ya migrada no debe repetirlo. Las
  /// claves viejas se dejan tal cual, por si algo fallase a medias.
  Future<void> _migrarDesdeSharedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await _migrarCanciones(prefs);
    await _migrarAfinaciones(prefs);
  }

  Future<void> _migrarCanciones(SharedPreferences prefs) async {
    final raw = prefs.getString('musicguide_songs_v1');
    if (raw == null || raw.isEmpty) return;
    List<dynamic> decoded;
    try {
      decoded = jsonDecode(raw) as List<dynamic>;
    } catch (_) {
      return;
    }
    await batch((b) {
      for (final e in decoded) {
        final song = Song.fromJson(e as Map<String, dynamic>);
        b.insert(
          canciones,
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
      }
    });
  }

  Future<void> _migrarAfinaciones(SharedPreferences prefs) async {
    final rawCustom = prefs.getString('acordia_afinaciones_custom_v1');
    if (rawCustom != null && rawCustom.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCustom) as List<dynamic>;
        await batch((b) {
          for (final e in decoded) {
            final a = Afinacion.fromJson(e as Map<String, dynamic>);
            if (a.id == null) continue;
            b.insert(
              afinacionesMias,
              AfinacionesMiasCompanion.insert(
                id: a.id!,
                nombre: a.nombre,
                cuerdas: a.cuerdas.join(','),
              ),
            );
          }
        });
      } catch (_) {
        // Formato inválido: se pierde esa migración puntual, no la app.
      }
    }

    final rawRapidas = prefs.getString('acordia_afinaciones_rapidas_v1');
    final claves = <String>[];
    if (rawRapidas != null && rawRapidas.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawRapidas) as List<dynamic>;
        claves.addAll(decoded.map((e) => e as String));
      } catch (_) {
        // Se cae al acceso rápido de fábrica, igual que hacía el repositorio.
      }
    }
    final definitivas = claves.isEmpty
        ? const [
            'preset:Estándar',
            'preset:Drop D',
            'preset:Open G',
            'preset:Open D',
            'preset:DADGAD',
          ]
        : claves;
    await batch((b) {
      for (var i = 0; i < definitivas.length; i++) {
        b.insert(
          accesoRapido,
          AccesoRapidoCompanion.insert(clave: definitivas[i], posicion: i),
        );
      }
    });
  }
}
