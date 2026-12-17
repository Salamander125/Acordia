/// Evita que la pantalla se apague mientras se practica.
///
/// El problema: tocando la guitarra tienes las dos manos ocupadas, así que
/// pasas un minuto sin rozar el móvil. Para Android eso es inactividad y apaga
/// la pantalla según lo que tenga puesto cada persona, justo en mitad de la
/// sesión.
///
/// La solución es la bandera `FLAG_KEEP_SCREEN_ON` de la ventana de Android, a
/// través de un canal propio ([_canal]). No se usa ningún paquete: son cuatro
/// líneas de Kotlin en `MainActivity`, y así no entra una dependencia más justo
/// antes de publicar.
///
/// Importante para la batería: esa bandera va atada a la ventana de la app, no
/// al sistema. En cuanto Acordia pasa al fondo deja de tener efecto, de modo
/// que **no se puede quedar la pantalla encendida por un despiste**. Aun así,
/// se suelta siempre al salir de la pantalla de práctica.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class PantallaActiva {
  const PantallaActiva._();

  static const MethodChannel _canal = MethodChannel('acordia/pantalla');

  /// Pide ([valor] `true`) o suelta ([valor] `false`) que la pantalla siga
  /// encendida. Fuera de Android no hace nada, y nunca lanza: si el canal no
  /// está (un test, otra plataforma), se queda como estaba.
  static Future<void> mantener(bool valor) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _canal.invokeMethod<void>('mantenerEncendida', valor);
    } on MissingPluginException {
      // Sin canal nativo (tests, escritorio): no es un error, es que no aplica.
    } on PlatformException {
      // Que no se pueda mantener la pantalla no debe tumbar la práctica.
    }
  }
}
