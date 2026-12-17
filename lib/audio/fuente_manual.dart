/// Fuente de respuesta que no escucha nada: el usuario confirma él mismo con
/// el botón "Lo tengo". Vive detrás de la misma [FuenteDeRespuesta] que el
/// micrófono para que la sesión no sepa, ni le importe, cuál de las dos tiene
/// delante — y de paso es el doble de pruebas para lo que no usa micro.
library;

import 'detector_acordes.dart' show LecturaAcorde;
import 'fuente_respuesta.dart';

class FuenteManual implements FuenteDeRespuesta {
  @override
  void Function()? onAcierto;

  @override
  void Function(LecturaAcorde)? onLectura;

  @override
  Future<bool> tienePermiso() async => true;

  @override
  Future<void> iniciar(
    List<double> plantilla, {
    List<List<double>> rivales = const [],
    void Function(Object error)? onError,
  }) async {}

  @override
  void objetivoNuevo(List<double> plantilla, {List<List<double>> rivales = const []}) {}

  @override
  Future<void> parar() async {}

  @override
  void dispose() {}
}
