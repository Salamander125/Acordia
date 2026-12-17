import 'package:drift/drift.dart';

/// Las afinaciones que crea la persona (Árbol 4, reemplaza la clave
/// `acordia_afinaciones_custom_v1`). `cuerdas` guarda los números MIDI de
/// cada cuerda separados por coma (de la 6ª a la 1ª): es una sola magnitud
/// compuesta -una afinación-, no una lista de valores sueltos, así que no
/// hace falta una tabla aparte para cada cuerda.
@DataClassName('AfinacionMiaRow')
class AfinacionesMias extends Table {
  TextColumn get id => text()();
  TextColumn get nombre => text()();
  TextColumn get cuerdas => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
        "CHECK (cuerdas <> '')",
      ];

  @override
  bool get isStrict => true;
}

/// El acceso rápido del afinador: qué afinaciones están "a mano" y en qué
/// orden (reemplaza `acordia_afinaciones_rapidas_v1`). `clave` es
/// [Afinacion.clave] ("preset:Nombre" o "custom:id"); se resuelve contra la
/// biblioteca al leer, igual que hacía el repositorio en SharedPreferences.
@DataClassName('AccesoRapidoRow')
class AccesoRapido extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get clave => text()();
  IntColumn get posicion => integer()();

  @override
  List<String> get customConstraints => const [
        'UNIQUE (posicion)',
      ];

  @override
  bool get isStrict => true;
}
