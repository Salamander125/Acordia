import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// El logotipo de Acordia: una baldosa con el degradado de marca y, dentro,
/// el diagrama de un **Fa con cejilla**.
///
/// El acorde no es casual. El Fa es la primera pared contra la que choca todo
/// el que empieza con la guitarra, y la cejilla cruzando el mástil se reconoce
/// de un vistazo incluso a tamaño de icono. Antes había tres dedos sueltos
/// formando un triángulo, que es un Re: correcto, pero no dice nada.
///
/// Sabe **dibujarse a sí mismo**: con [progress] entre 0 y 1 la baldosa crece,
/// las líneas de la rejilla se extienden desde su centro hacia los extremos y
/// los tres puntos aparecen con un rebote, uno tras otro. A 1 es el logo
/// completo.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44, this.progress = 1});

  final double size;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandMarkPainter(progress: progress.clamp(0, 1)),
      ),
    );
  }
}

/// El logotipo dibujándose una vez al aparecer.
class AnimatedBrandMark extends StatefulWidget {
  const AnimatedBrandMark({
    super.key,
    this.size = 44,
    this.duration = const Duration(milliseconds: 1500),
    this.delay = Duration.zero,
  });

  final double size;
  final Duration duration;
  final Duration delay;

  @override
  State<AnimatedBrandMark> createState() => _AnimatedBrandMarkState();
}

class _AnimatedBrandMarkState extends State<AnimatedBrandMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    final total = widget.delay + widget.duration;
    _controller = AnimationController(vsync: this, duration: total);
    final start = total.inMilliseconds == 0
        ? 0.0
        : (widget.delay.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: Curves.linear),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) =>
          BrandMark(size: widget.size, progress: _progress.value),
    );
  }
}

/// Avance de un tramo de la animación: 0 antes de [start], 1 pasado [end].
double _seg(double p, double start, double end) =>
    ((p - start) / (end - start)).clamp(0.0, 1.0);

/// Pinta la marca de Acordia en cualquier lienzo, al margen del árbol de
/// widgets. Lo usa [BrandMark] y también el generador de iconos de Android
/// (`tool/generar_iconos.dart`), para que **el icono del móvil salga del mismo
/// código que el logo de la app** y no puedan desincronizarse nunca.
///
/// Con [baldosa] en `false` dibuja solo el diagrama del Fa, sin la caja con
/// degradado: es lo que pide la capa de primer plano del icono adaptativo de
/// Android, que lleva el fondo en una capa aparte.
void pintarMarcaAcordia(
  Canvas canvas,
  Size size, {
  double progress = 1,
  bool baldosa = true,
}) {
  final s = size.shortestSide;
  final p = progress.clamp(0.0, 1.0);

  // 1. La baldosa: crece y aparece.
  final tileIn = Curves.easeOutBack.transform(_seg(p, 0, 0.34));
  final scale = 0.80 + 0.20 * tileIn;
  final tileAlpha = _seg(p, 0, 0.22);
  if (tileAlpha <= 0) return;

  final rect = Offset.zero & Size(s, s);

  canvas.save();
  canvas.translate(s / 2, s / 2);
  // Sin baldosa no hay caja que rebote: el diagrama se queda quieto.
  canvas.scale(baldosa ? scale : 1.0);
  canvas.translate(-s / 2, -s / 2);
  // El fundido se aplica a todo el logo de una vez: en un Paint con shader,
  // el color no pinta nada.
  canvas.saveLayer(
    rect,
    Paint()..color = Colors.white.withValues(alpha: tileAlpha),
  );

  if (baldosa) {
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(s * 0.28));
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppTheme.brandGradient,
        ).createShader(rect),
    );

    // Un brillo sutil en la esquina superior, como luz de foco sobre la caja.
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.5, -0.7),
          radius: 1.1,
          colors: [
            Colors.white.withValues(alpha: 0.28),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  final pad = s * 0.24;
  final inner = Rect.fromLTRB(pad, pad, s - pad, s - pad);

  const strings = 4;
  const frets = 3;
  final xs = List<double>.generate(
    strings,
    (i) => inner.left + inner.width * i / (strings - 1),
  );
  final ys = List<double>.generate(
    frets,
    (j) => inner.top + inner.height * j / (frets - 1),
  );

  final gridPaint = Paint()
    ..strokeWidth = s * 0.03
    ..strokeCap = StrokeCap.round;

  // 2. La rejilla: cada línea se extiende desde su centro, escalonada.
  for (var i = 0; i < xs.length; i++) {
    final f = Curves.easeOutCubic.transform(
      _seg(p, 0.20 + i * 0.045, 0.20 + i * 0.045 + 0.26),
    );
    if (f <= 0) continue;
    final cy = inner.center.dy;
    final half = inner.height / 2 * f;
    gridPaint.color = Colors.white.withValues(alpha: 0.42);
    canvas.drawLine(
      Offset(xs[i], cy - half),
      Offset(xs[i], cy + half),
      gridPaint,
    );
  }
  for (var j = 0; j < ys.length; j++) {
    final f = Curves.easeOutCubic.transform(
      _seg(p, 0.30 + j * 0.05, 0.30 + j * 0.05 + 0.26),
    );
    if (f <= 0) continue;
    final cx = inner.center.dx;
    final half = inner.width / 2 * f;
    gridPaint.color = Colors.white.withValues(alpha: 0.42);
    canvas.drawLine(
      Offset(cx - half, ys[j]),
      Offset(cx + half, ys[j]),
      gridPaint,
    );
  }

  final r = s * 0.085;

  // 3. La cejilla: barre el mástil de lado a lado, como se hace de verdad.
  final barre = Curves.easeOutCubic.transform(_seg(p, 0.50, 0.76));
  if (barre > 0) {
    final x0 = xs.first;
    canvas.drawLine(
      Offset(x0, ys[0]),
      Offset(x0 + (xs.last - x0) * barre, ys[0]),
      Paint()
        ..color = Colors.white
        ..strokeWidth = r * 1.9
        ..strokeCap = StrokeCap.round,
    );
  }

  // 4. Los otros tres dedos, con rebote y uno detrás de otro.
  final dots = [
    Offset(xs[3], ys[1]),
    Offset(xs[1], ys[2]),
    Offset(xs[2], ys[2]),
  ];
  for (var i = 0; i < dots.length; i++) {
    final f = Curves.elasticOut.transform(
      _seg(p, 0.64 + i * 0.07, 0.64 + i * 0.07 + 0.36),
    );
    if (f <= 0) continue;
    canvas.drawCircle(dots[i], r * f, Paint()..color = Colors.white);
  }

  canvas.restore();
  canvas.restore();
}

class _BrandMarkPainter extends CustomPainter {
  _BrandMarkPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) =>
      pintarMarcaAcordia(canvas, size, progress: progress);

  @override
  bool shouldRepaint(covariant _BrandMarkPainter old) =>
      old.progress != progress;
}

/// La marca completa: logo + nombre con degradado y, opcionalmente, el lema.
class BrandLockup extends StatelessWidget {
  const BrandLockup({
    super.key,
    this.markSize = 44,
    this.showTagline = true,
    this.animateMark = false,
  });

  final double markSize;
  final bool showTagline;

  /// Si es `true`, el logo se dibuja a sí mismo al aparecer.
  final bool animateMark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.headlineMedium?.copyWith(
      fontSize: markSize * 0.56,
      height: 1.0,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        animateMark
            ? AnimatedBrandMark(size: markSize)
            : BrandMark(size: markSize),
        SizedBox(width: markSize * 0.34),
        // Flexible: el nombre y el lema ceden ancho antes de desbordar la fila
        // en una pantalla estrecha.
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ShaderMask(
                shaderCallback: (rect) =>
                    const LinearGradient(colors: AppTheme.brandGradient)
                        .createShader(rect),
                child: Text(
                  AppTheme.appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle?.copyWith(color: Colors.white),
                ),
              ),
              if (showTagline) ...[
                SizedBox(height: markSize * 0.08),
                Text(
                  AppTheme.tagline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
