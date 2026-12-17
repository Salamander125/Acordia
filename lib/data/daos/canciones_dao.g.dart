// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'canciones_dao.dart';

// ignore_for_file: type=lint
mixin _$CancionesDaoMixin on DatabaseAccessor<AppDatabase> {
  $CancionesTable get canciones => attachedDatabase.canciones;
  CancionesDaoManager get managers => CancionesDaoManager(this);
}

class CancionesDaoManager {
  final _$CancionesDaoMixin _db;
  CancionesDaoManager(this._db);
  $$CancionesTableTableManager get canciones =>
      $$CancionesTableTableManager(_db.attachedDatabase, _db.canciones);
}
