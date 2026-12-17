/// Genera los iconos de Android **desde el propio logo de la app**.
///
/// No es un test: es una herramienta que se ejecuta a mano cuando el logo
/// cambia. Vive en `tool/` justo para que `flutter test` no la arrastre.
///
///     flutter test tool/generar_iconos.dart
///
/// Usa [pintarMarcaAcordia], el mismo código que dibuja la marca dentro de la
/// app, así que el icono del lanzador **no puede desincronizarse** del logo.
/// Necesita el motor de Flutter para rasterizar (de ahí `flutter test` y no
/// `dart run`).
///
/// Escribe tres cosas en `android/app/src/main/res`:
///  - `mipmap-*/ic_launcher.png`: el icono clásico (Android 7 y anteriores),
///    con su baldosa de degradado.
///  - `mipmap-*/ic_launcher_foreground.png`: la capa de primer plano del icono
///    adaptativo (Android 8+), solo el diagrama del Fa en blanco. También hace
///    de capa monocroma para los iconos temáticos de Android 13+.
///  - los XML del icono adaptativo y su fondo de degradado.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:acordia/theme/app_theme.dart';
import 'package:acordia/widgets/brand_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const String _res = 'android/app/src/main/res';

/// Densidades de Android y su factor respecto a mdpi.
const Map<String, double> _densidades = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

Future<void> _png(
  String ruta,
  int lado,
  void Function(Canvas canvas, double lado) pintar,
) async {
  final grabadora = ui.PictureRecorder();
  final canvas = Canvas(grabadora);
  pintar(canvas, lado.toDouble());
  final imagen = await grabadora.endRecording().toImage(lado, lado);
  final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
  File(ruta)
    ..createSync(recursive: true)
    ..writeAsBytesSync(datos!.buffer.asUint8List());
  // ignore: avoid_print
  print('  $ruta  (${lado}px)');
}

String _hex(Color c) =>
    '#${((c.a * 255).round() << 24 | (c.r * 255).round() << 16 | (c.g * 255).round() << 8 | (c.b * 255).round()).toRadixString(16).padLeft(8, '0').toUpperCase()}';

void main() {
  testWidgets('genera los iconos de Android desde el logo de la app',
      (tester) async {
    // `runAsync` es imprescindible: dentro de un test el reloj es falso, y
    // rasterizar (`toImage`) lo resuelve el motor de verdad. Sin esto, la
    // segunda imagen se queda esperando para siempre.
    await tester.runAsync(_generar);
  });
}

Future<void> _generar() async {
  {
    for (final d in _densidades.entries) {
      final dir = '$_res/mipmap-${d.key}';

      // Icono clásico: el logo completo, tal cual se ve en la app.
      await _png('$dir/ic_launcher.png', (48 * d.value).round(), (canvas, s) {
        pintarMarcaAcordia(canvas, Size(s, s));
      });

      // Primer plano del adaptativo: solo el diagrama. Android solo garantiza
      // el 66% central (las máscaras recortan el resto, y algunas son
      // circulares). El diagrama ocupa el 52% del lienzo, así que un 1,15 lo
      // deja en el 60%: llena bien y no se puede comer ni una esquina.
      await _png('$dir/ic_launcher_foreground.png', (108 * d.value).round(),
          (canvas, s) {
        canvas.translate(s / 2, s / 2);
        canvas.scale(1.15);
        canvas.translate(-s / 2, -s / 2);
        pintarMarcaAcordia(canvas, Size(s, s), baldosa: false);
      });
    }

    // El fondo del icono adaptativo: el degradado de marca, en XML (nítido a
    // cualquier tamaño y no pesa nada).
    final g = AppTheme.brandGradient;
    File('$_res/drawable/ic_launcher_background.xml')
      ..createSync(recursive: true)
      ..writeAsStringSync('''
<?xml version="1.0" encoding="utf-8"?>
<!-- Generado por tool/generar_iconos.dart desde AppTheme.brandGradient. -->
<shape xmlns:android="http://schemas.android.com/apk/res/android"
    android:shape="rectangle">
    <gradient
        android:type="linear"
        android:angle="315"
        android:startColor="${_hex(g.first)}"
        android:centerColor="${_hex(g[g.length ~/ 2])}"
        android:endColor="${_hex(g.last)}" />
</shape>
''');

    const adaptativo = '''
<?xml version="1.0" encoding="utf-8"?>
<!-- Generado por tool/generar_iconos.dart. -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
''';
    for (final v in ['anydpi-v26', 'anydpi-v33']) {
      File('$_res/mipmap-$v/ic_launcher.xml')
        ..createSync(recursive: true)
        ..writeAsStringSync(adaptativo);
    }
    // ignore: avoid_print
    print('Iconos generados.');
  }
}
