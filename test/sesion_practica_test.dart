/// `SesionDePractica` (Árbol 5): orquesta el bucle, probada sin pantalla.
///
/// Nada aquí monta un widget: es la prueba de que separar Reto/Juez/Fuente de
/// la vista no es solo una promesa de diseño, sino algo que de verdad se
/// puede ejercitar sin un `pumpWidget`.
library;

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/audio/detector_acordes.dart' show LecturaAcorde;
import 'package:acordia/audio/fuente_respuesta.dart';
import 'package:acordia/models/practice.dart';
import 'package:acordia/services/chord_library.dart';
import 'package:acordia/services/chord_service.dart';
import 'package:acordia/services/sesion_practica.dart';

/// Fuente de mentira: no escucha nada por su cuenta, pero deja que el test
/// dispare un acierto cuando quiera, como haría el micro de verdad.
class FuenteFalsa implements FuenteDeRespuesta {
  @override
  void Function()? onAcierto;
  @override
  void Function(LecturaAcorde)? onLectura;

  bool preparada = false;
  int vecesObjetivoNuevo = 0;

  @override
  Future<bool> tienePermiso() async => true;

  @override
  Future<void> iniciar(
    List<double> plantilla, {
    List<List<double>> rivales = const [],
    void Function(Object error)? onError,
  }) async {
    preparada = true;
  }

  @override
  void objetivoNuevo(List<double> plantilla, {List<List<double>> rivales = const []}) {
    vecesObjetivoNuevo++;
  }

  @override
  Future<void> parar() async {}

  @override
  void dispose() {}

  void disparar() => onAcierto?.call();
}

void main() {
  late ChordService service;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    final g = File('assets/chords/guitar.json').readAsStringSync();
    final p = File('assets/chords/piano.json').readAsStringSync();
    service = ChordService(ChordLibrary.parse(guitarJson: g, pianoJson: p));
  });

  SesionDePractica crear({
    PracticeMode mode = PracticeMode.hastaAcertar,
    FuenteDeRespuesta? fuente,
  }) =>
      SesionDePractica(
        service: service,
        settings: PracticeSettings(mode: mode, nivelMax: 6),
        fuente: fuente,
        aleatorio: Random(7),
      );

  test('empezar() prepara la fuente y deja un reto puesto', () async {
    final fuente = FuenteFalsa();
    final sesion = crear(fuente: fuente);
    await sesion.empezar();

    expect(sesion.actual, isNotNull);
    expect(fuente.preparada, isTrue);
    expect(sesion.escuchando, isTrue);
    addTearDown(sesion.dispose);
  });

  test('confirmar() a mano anota el acierto y cambia de reto', () async {
    final sesion = crear(fuente: FuenteFalsa());
    await sesion.empezar();
    addTearDown(sesion.dispose);

    final primero = sesion.actual;
    sesion.confirmar();

    expect(sesion.hechos, 1);
    expect(sesion.racha, 1);
    expect(sesion.actual, isNot(same(primero)));
  });

  test('el acierto por fuente sigue el mismo camino que el botón', () async {
    final fuente = FuenteFalsa();
    final sesion = crear(fuente: fuente);
    await sesion.empezar();
    addTearDown(sesion.dispose);

    final primero = sesion.actual;
    fuente.disparar();

    expect(sesion.hechos, 1);
    expect(sesion.actual, isNot(same(primero)));
    // Cambiar de reto avisa a la fuente del nuevo objetivo.
    expect(fuente.vecesObjetivoNuevo, greaterThanOrEqualTo(1));
  });

  test('varios aciertos seguidos suman racha y mejor racha', () async {
    final sesion = crear(fuente: FuenteFalsa());
    await sesion.empezar();
    addTearDown(sesion.dispose);

    for (var i = 0; i < 4; i++) {
      sesion.confirmar();
    }

    expect(sesion.hechos, 4);
    expect(sesion.racha, 4);
    expect(sesion.mejorRacha, 4);
  });

  test('descubrimiento no usa fuente ninguna y navega por índice', () async {
    final sesion = crear(mode: PracticeMode.descubrimiento);
    await sesion.empezar();
    addTearDown(sesion.dispose);

    expect(sesion.escuchando, isFalse);
    expect(sesion.indice, 0);

    sesion.navegarIndice(1);
    expect(sesion.indice, 1);

    // No retrocede más allá del principio.
    sesion.navegarIndice(-5);
    expect(sesion.indice, 0);
  });

  test('a ciegas sigue el mismo camino de acierto que los demás modos', () async {
    final sesion = crear(mode: PracticeMode.aCiegas, fuente: FuenteFalsa());
    await sesion.empezar();
    addTearDown(sesion.dispose);

    final primero = sesion.actual;
    sesion.confirmar();

    expect(sesion.hechos, 1);
    expect(sesion.actual, isNot(same(primero)));
  });

  test('cada notifyListeners real dispara a quien escucha', () async {
    final sesion = crear(fuente: FuenteFalsa());
    var avisos = 0;
    sesion.addListener(() => avisos++);
    await sesion.empezar();
    addTearDown(sesion.dispose);

    final antes = avisos;
    sesion.confirmar();
    expect(avisos, greaterThan(antes));
  });
}
