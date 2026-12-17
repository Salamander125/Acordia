import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/data/daos/afinaciones_dao.dart';
import 'package:acordia/data/db/app_database.dart';
import 'package:acordia/models/afinacion.dart';
import 'package:acordia/services/afinacion_repository.dart';

void main() {
  test('La referencia La4 = 440 Hz es MIDI 69', () {
    expect(hzDeMidi(69), closeTo(440, 0.001));
    expect(nombreDeMidi(69), 'A');
    expect(midiDeHz(440), closeTo(69, 0.001));
  });

  test('La afinación estándar son las notas correctas, sin octava', () {
    final estandar = afinacionesGuitarra.first;
    expect(estandar.nombre, 'Estándar');
    expect(estandar.cuerdas.map(nombreDeMidi).toList(),
        ['E', 'A', 'D', 'G', 'B', 'E']);
  });

  test('El afinado dirigido elige la cuerda correcta por su altura', () {
    final estandar = afinacionesGuitarra.first;

    // Mi grave justo (82.41 Hz): 6ª cuerda (índice 0), afinada.
    final grave = estandar.cuerdaMasCercana(hzDeMidi(40));
    expect(grave.cuerda, 0);
    expect(grave.cents, closeTo(0, 0.5));

    // Mi agudo (329.63 Hz): 1ª cuerda (índice 5), no la 6ª, pese a ser "mi".
    final agudo = estandar.cuerdaMasCercana(hzDeMidi(64));
    expect(agudo.cuerda, 5);

    // Un pelo por debajo del mi grave: la misma cuerda, pero grave (cents < 0).
    final flojo = estandar.cuerdaMasCercana(hzDeMidi(40) * 0.99);
    expect(flojo.cuerda, 0);
    expect(flojo.cents, lessThan(0));
  });

  test('Transponer medio tono abajo baja cada cuerda un semitono', () {
    final estandar = afinacionesGuitarra.first;
    final medioAbajo = estandar.transportar(-1);
    for (var i = 0; i < estandar.cuerdas.length; i++) {
      expect(medioAbajo.cuerdas[i], estandar.cuerdas[i] - 1);
    }
    // Estándar −1 = mi bemol en cada cuerda.
    expect(medioAbajo.cuerdas.first, 39);
    expect(nombreDeMidi(medioAbajo.cuerdas.first), 'D♯'); // = Mi♭
  });

  test('etiquetaOffset describe tonos y medios tonos', () {
    expect(etiquetaOffset(0), 'original');
    expect(etiquetaOffset(-1), 'medio abajo');
    expect(etiquetaOffset(-2), '1 tono abajo');
    expect(etiquetaOffset(-3), '1 tono y medio abajo');
    expect(etiquetaOffset(2), '1 tono arriba');
  });

  test('La clave distingue presets (por nombre) de las mías (por id)', () {
    expect(afinacionesGuitarra.first.clave, 'preset:Estándar');
    const mia = Afinacion('Mi dropeada', [38, 45, 50, 55, 59, 64], id: 'abc');
    expect(mia.clave, 'custom:abc');
    expect(mia.esMia, isTrue);
    expect(afinacionesGuitarra.first.esMia, isFalse);
  });

  test('JSON de una afinación mía va y vuelve sin perder nada', () {
    const mia = Afinacion('Mi afinación', [40, 45, 50, 55, 59, 64], id: 'x1');
    final ida = Afinacion.fromJson(mia.toJson());
    expect(ida.id, 'x1');
    expect(ida.nombre, 'Mi afinación');
    expect(ida.cuerdas, [40, 45, 50, 55, 59, 64]);
    expect(ida.esMia, isTrue);
  });

  group('AfinacionRepository', () {
    // Una BDD nueva, en memoria, por test: nada de disco ni de
    // SharedPreferences, y ningún test ve lo que escribió otro.
    late AppDatabase db;
    AfinacionRepository nuevoRepo() =>
        AfinacionRepository(dao: AfinacionesDao(db));

    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    Afinacion mia(String id, String nombre) =>
        Afinacion(nombre, const [38, 45, 50, 55, 59, 64], id: id);

    test('De fábrica: cinco a mano y ninguna mía', () async {
      final repo = nuevoRepo();
      await repo.load();
      expect(repo.mias, isEmpty);
      expect(repo.rapidas.map((a) => a.nombre).toList(),
          ['Estándar', 'Drop D', 'Open G', 'Open D', 'DADGAD']);
      expect(repo.biblioteca.length, afinacionesGuitarra.length);
    });

    test('Guardar una mía la añade a mis afinaciones y al acceso rápido',
        () async {
      final repo = nuevoRepo();
      await repo.load();
      final a = mia('m1', 'La mía');
      await repo.guardarMia(a);
      expect(repo.mias.single.nombre, 'La mía');
      expect(repo.estaEnRapidas(a), isTrue);
      expect(repo.rapidas.any((x) => x.clave == a.clave), isTrue);
      expect(repo.biblioteca.length, afinacionesGuitarra.length + 1);
    });

    test('Borrar una mía la quita de todo', () async {
      final repo = nuevoRepo();
      await repo.load();
      final a = mia('m1', 'La mía');
      await repo.guardarMia(a);
      await repo.borrarMia('m1');
      expect(repo.mias, isEmpty);
      expect(repo.estaEnRapidas(a), isFalse);
    });

    test('fijarRapidas respeta el orden; vacío vuelve a las de fábrica',
        () async {
      final repo = nuevoRepo();
      await repo.load();
      final dropD = afinacionesGuitarra[1];
      final estandar = afinacionesGuitarra[0];
      await repo.fijarRapidas([dropD, estandar]);
      expect(repo.rapidas.map((a) => a.nombre).toList(), ['Drop D', 'Estándar']);
      await repo.fijarRapidas([]);
      expect(repo.rapidas.length, 5);
    });

    test('Lo guardado sobrevive a recargar (otro repositorio)', () async {
      final uno = nuevoRepo();
      await uno.load();
      await uno.guardarMia(mia('m1', 'Persistente'));

      // Mismo almacén, otra instancia: simula reabrir la app.
      final dos = nuevoRepo();
      await dos.load();
      expect(dos.mias.single.nombre, 'Persistente');
      expect(dos.rapidas.any((a) => a.id == 'm1'), isTrue);
    });

    test('Una clave huérfana (mía borrada a mano) no rompe el acceso rápido',
        () async {
      // Simula una mía borrada a mano en la BDD: queda su clave en el acceso
      // rápido pero no la afinación.
      await AfinacionesDao(db)
          .fijarClavesRapidas(const ['preset:Estándar', 'custom:fantasma']);
      final repo = nuevoRepo();
      await repo.load();
      expect(repo.rapidas.map((a) => a.nombre).toList(), ['Estándar']);
    });
  });
}
