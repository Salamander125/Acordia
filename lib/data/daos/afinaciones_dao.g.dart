// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'afinaciones_dao.dart';

// ignore_for_file: type=lint
mixin _$AfinacionesDaoMixin on DatabaseAccessor<AppDatabase> {
  $AfinacionesMiasTable get afinacionesMias => attachedDatabase.afinacionesMias;
  $AccesoRapidoTable get accesoRapido => attachedDatabase.accesoRapido;
  AfinacionesDaoManager get managers => AfinacionesDaoManager(this);
}

class AfinacionesDaoManager {
  final _$AfinacionesDaoMixin _db;
  AfinacionesDaoManager(this._db);
  $$AfinacionesMiasTableTableManager get afinacionesMias =>
      $$AfinacionesMiasTableTableManager(
        _db.attachedDatabase,
        _db.afinacionesMias,
      );
  $$AccesoRapidoTableTableManager get accesoRapido =>
      $$AccesoRapidoTableTableManager(_db.attachedDatabase, _db.accesoRapido);
}
