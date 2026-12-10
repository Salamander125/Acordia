import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Capa de **grano de película** que se superpone a los fondos para que no se
/// vean como un degradado digital plano.
///
/// El grano es una textura de 96×96 píxeles generada una sola vez en memoria
/// (sin ningún archivo de imagen) y repetida por toda la pantalla con un
/// [ImageShader]. Al estar cacheada en un `static`, se crea una vez por
/// ejecución y repintarla cuesta prácticamente nada.
class GrainOverlay extends StatefulWidget {
  const GrainOverlay({super.key, this.opacity = 1.0});

  /// Factor extra sobre la intensidad base (ya de por sí muy baja).
  final double opacity;

  @override
  State<GrainOverlay> createState() => _GrainOverlayState();
}

class _GrainOverlayState extends State<GrainOverlay> {
  static Future<ui.Image>? _tile;
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _tile ??= _buildTile(96, 7);
    _tile!.then((image) {
      if (!mounted) return;
      setState(() => _image = image);
    });
  }

  /// Construye la baldosa de ruido. Cada píxel es blanco o negro con un alfa
  /// muy bajo; los valores se guardan premultiplicados para que se vea igual
  /// sea como sea que el motor interprete el formato.
  static Future<ui.Image> _buildTile(int size, int seed) {
    final random = math.Random(seed);
    final pixels = Uint8List(size * size * 4);
    for (var i = 0; i < size * size; i++) {
      final alpha = random.nextInt(16);
      final value = random.nextBool() ? alpha : 0;
      final o = i * 4;
      pixels[o] = value;
      pixels[o + 1] = value;
      pixels[o + 2] = value;
      pixels[o + 3] = alpha;
    }
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      size,
      size,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    return completer.future;
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(
        painter: _GrainPainter(image: image, opacity: widget.opacity),
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  _GrainPainter({required this.image, required this.opacity});

  final ui.Image image;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = ImageShader(
        image,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.identity().storage,
      );
    if (opacity >= 1) {
      canvas.drawRect(rect, paint);
      return;
    }
    canvas.saveLayer(
      rect,
      Paint()..color = Colors.white.withValues(alpha: opacity.clamp(0, 1)),
    );
    canvas.drawRect(rect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GrainPainter old) =>
      old.image != image || old.opacity != opacity;
}
