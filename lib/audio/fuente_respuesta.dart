/// De dónde sale la confirmación de que el acorde objetivo se ha tocado.
///
/// Hoy hay dos fuentes: el micrófono ([DetectorAcordes]) y el botón "Lo
/// tengo" ([FuenteManual], que no escucha nada). Los modos de práctica piden
/// siempre contra esta interfaz, nunca contra una fuente concreta — así,
/// cuando llegue una fuente nueva (voz, MIDI...) no hace falta tocar ni un
/// modo: es la pieza clave del Árbol 5, tal como la nombra el plan.
library;

import 'detector_acordes.dart' show LecturaAcorde;

abstract interface class FuenteDeRespuesta {
  /// Si esta fuente puede usarse ahora mismo (p. ej. hay permiso de micro).
  /// Una fuente sin disponibilidad se deja de lado: queda solo el botón.
  Future<bool> tienePermiso();

  /// Empieza a vigilar con un primer objetivo (su plantilla de croma).
  Future<void> iniciar(
    List<double> plantilla, {
    List<List<double>> rivales,
    void Function(Object error)? onError,
  });

  /// Cambia el objetivo al pasar de acorde, sin reiniciar la fuente entera.
  void objetivoNuevo(List<double> plantilla, {List<List<double>> rivales});

  Future<void> parar();
  void dispose();

  /// Se llama una sola vez cuando la fuente da el objetivo por confirmado.
  set onAcierto(void Function()? callback);

  /// Señal en vivo opcional (p. ej. el parecido del micro), para medidores.
  /// Una fuente que no tenga nada que reportar simplemente no la llama.
  set onLectura(void Function(LecturaAcorde lectura)? callback);
}
