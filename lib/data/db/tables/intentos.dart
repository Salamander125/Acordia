import 'package:drift/drift.dart';

/// La tabla central del Árbol 4: un `intento` por cada reto resuelto en un
/// modo de juego (descubrimiento no cuenta, no tiene veredicto). Toda la
/// Sección D (Árbol 11: racha, puntos débiles, récords) sale de consultas
/// sobre esta tabla, nunca de un contador guardado aparte.
@DataClassName('IntentoRow')
class Intentos extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Nombre del acorde pedido (`CartaJuego.nombre`), tal cual lo puntúa el
  /// `Juez`. No hay tabla de acordes que referenciar: la base de acordes vive
  /// en los assets de chords-db, no en la BDD.
  TextColumn get acorde => text()();

  TextColumn get instrumento =>
      text().check(instrumento.isIn(const ['guitarra', 'piano']))();

  TextColumn get modo => text().check(modo.isIn(const [
        'descubrimiento',
        'contrarreloj',
        'hastaAcertar',
        'aCiegas',
      ]))();

  BoolColumn get acertado => boolean()();

  /// 0..1: cuánto se tardó, no si acertó o no (eso ya lo dice [acertado]).
  RealColumn get calidad => real()();

  IntColumn get duracionMs => integer()();

  /// Instante real (UTC, milisegundos desde época) en que se resolvió.
  IntColumn get enUtcMs => integer()();

  @override
  List<String> get customConstraints => const [
        'CHECK (calidad >= 0 AND calidad <= 1)',
        'CHECK (duracion_ms >= 0)',
      ];

  @override
  bool get isStrict => true;
}
