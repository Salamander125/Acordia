package com.acordia.app

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Deja que Dart pida que la pantalla no se apague.
 *
 * Mientras practicas acordes puedes pasarte un minuto entero sin tocar el
 * móvil: estás con las dos manos en la guitarra. Para Android eso es una
 * pantalla inactiva, y la apaga según lo tenga configurado cada persona.
 *
 * Se usa FLAG_KEEP_SCREEN_ON y no un wake lock a propósito: la bandera va atada
 * a ESTA ventana, así que el sistema la ignora en cuanto la app pasa al fondo y
 * no hay forma de dejarse la pantalla encendida por un descuido. Tampoco
 * mantiene despierta la CPU ni pide permisos.
 */
class MainActivity : FlutterActivity() {
    private val canal = "acordia/pantalla"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, canal)
            .setMethodCallHandler { llamada, resultado ->
                when (llamada.method) {
                    "mantenerEncendida" -> {
                        if (llamada.arguments as? Boolean == true) {
                            window.addFlags(
                                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                            )
                        } else {
                            window.clearFlags(
                                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                            )
                        }
                        resultado.success(null)
                    }
                    else -> resultado.notImplemented()
                }
            }
    }
}
