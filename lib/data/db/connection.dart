import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Abre el fichero `acordia.sqlite` en el almacenamiento propio de la app
/// (no en Documentos: nadie más que la app necesita verlo). Las pragmas de
/// aquí son por-conexión -no sobreviven en el fichero-, así que se repiten en
/// cada apertura, no solo al crearlo.
LazyDatabase abrirConexion() {
  return LazyDatabase(() async {
    final dir = await getApplicationSupportDirectory();
    final file = File(p.join(dir.path, 'acordia.sqlite'));
    // Sin isolate aparte a propósito: las tablas son pequeñas (un uso
    // personal, no miles de filas) y así no hay paso de mensajes entre
    // isolates que pueda dar tiempos de respuesta irregulares.
    return NativeDatabase(
      file,
      setup: (raw) {
        raw.execute('PRAGMA journal_mode = WAL;');
        raw.execute('PRAGMA synchronous = FULL;');
        raw.execute('PRAGMA foreign_keys = ON;');
        raw.execute('PRAGMA busy_timeout = 5000;');
      },
    );
  });
}
