// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'intentos_dao.dart';

// ignore_for_file: type=lint
mixin _$IntentosDaoMixin on DatabaseAccessor<AppDatabase> {
  $IntentosTable get intentos => attachedDatabase.intentos;
  IntentosDaoManager get managers => IntentosDaoManager(this);
}

class IntentosDaoManager {
  final _$IntentosDaoMixin _db;
  IntentosDaoManager(this._db);
  $$IntentosTableTableManager get intentos =>
      $$IntentosTableTableManager(_db.attachedDatabase, _db.intentos);
}
