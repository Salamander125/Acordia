import 'package:drift/drift.dart';

/// La biblioteca de canciones (Árbol 4). Reemplaza la clave de
/// `SharedPreferences` `musicguide_songs_v1`; `id` se conserva como texto
/// (el mismo uuid que ya tenía cada [Song]) para que la migración no invente
/// identidades nuevas.
@DataClassName('CancionRow')
class Canciones extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get artist => text().withDefault(const Constant(''))();
  TextColumn get youtubeUrl => text().withDefault(const Constant(''))();
  TextColumn get tabUrl => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get audioPath => text().nullable()();

  /// Instante real (UTC, milisegundos desde época), nunca local.
  IntColumn get createdAtUtcMs => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;
}
