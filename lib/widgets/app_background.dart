import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'grain.dart';

/// El fondo de Acordia: una **sala de ensayo** en lugar de un degradado.
///
/// Tiene cuatro capas, de atrás hacia delante:
///  1. El degradado base de madera/tinta cálida del tema.
///  2. Una trama tenue de cuerdas verticales y, abajo a la derecha, el motivo
///     del diagrama de acorde del logo como marca de agua. **Esto no se
///     mueve**, así que se pinta una vez y se queda en caché.
///  3. Tres focos de escenario (ámbar, cobre y verde agua) que derivan muy
///     despacio en órbitas distintas, así que la pantalla nunca está del todo
///     quieta ni se repite igual.
///  4. Grano de película ([GrainOverlay]) para quitarle el aspecto digital.
///
/// ## Por qué está partido en dos pinturas
///
/// Antes esto era un solo [CustomPainter] animado, y eso significaba repintar
/// las cuerdas y la marca de agua **sesenta veces por segundo** para dejarlas
/// exactamente donde estaban. En un portátil no se nota; en un móvil es
/// batería tirada a la basura.
///
/// Ahora la capa quieta vive en su propio [RepaintBoundary] y se pinta una
/// sola vez, y la de los focos se repinta mediante [CustomPainter.repaint], sin
/// reconstruir ni un widget.
///
/// ## Y por qué doce veces por segundo
///
/// Los focos tardan cuarenta y cuatro segundos en dar la vuelta. A ese ritmo,
/// entre dos fotogramas de sesenta por segundo se desplazan menos de un píxel:
/// repintar tan a menudo es trabajo que nadie puede ver. A doce por segundo el
/// movimiento sigue siendo continuo a la vista y cuesta la quinta parte.
class AppBackground extends StatefulWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AppBackground> createState() => _AppBackgroundState();
}

class _AppBackgroundState extends State<AppBackground>
    with SingleTickerProviderStateMixin {
  /// Lo que tarda una vuelta completa de los focos.
  static const Duration _cycle = Duration(seconds: 44);

  /// Repintados por segundo de la capa de focos.
  static const int _fps = 12;

  /// Posiciones distintas en todo el ciclo. Pasar de aquí no se ve.
  static const int _steps = 44 * _fps;

  late final AnimationController _controller;

  /// La fase que mira el pintor de focos. Al ser un [ValueListenable] pasado a
  /// [CustomPainter.repaint], cada cambio repinta **solo** esa capa: no
  /// reconstruye widgets ni toca el resto del árbol.
  final ValueNotifier<double> _phase = ValueNotifier<double>(0);

  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _cycle)
      ..addListener(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Si el sistema pide menos movimiento, el fondo se queda quieto. No es un
    // adorno: para quien le marea el movimiento, es la diferencia entre poder
    // usar la app o no.
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce == _reduceMotion && _controller.isAnimating != reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.stop();
      _phase.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  /// El controlador late a la frecuencia de pantalla, pero aquí solo se compara
  /// un número: la fase sube de escalón cada 1/[_fps] de segundo, y únicamente
  /// entonces se avisa al pintor.
  void _onTick() {
    final quantized = (_controller.value * _steps).floor() / _steps;
    if (quantized != _phase.value) _phase.value = quantized;
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onTick)
      ..dispose();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Toda la paleta del fondo sale de la extensión del tema, así que cuando una
    // pantalla se envuelve en el Theme de un instrumento, el fondo se tiñe solo.
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors.backgroundGradient,
        ),
      ),
      child: Stack(
        children: [
          // Capa quieta: una sola pintura en toda la vida de la pantalla.
          Positioned.fill(
            child: RepaintBoundary(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _TexturePainter(texture: colors.texture),
                ),
              ),
            ),
          ),
          // Capa viva: se repinta sola, aislada del resto.
          Positioned.fill(
            child: RepaintBoundary(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _LightsPainter(
                    phase: _phase,
                    glow: colors.glow,
                    dark: dark,
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: RepaintBoundary(
              child: GrainOverlay(opacity: dark ? 1.0 : 0.6),
            ),
          ),
          Positioned.fill(child: widget.child),
        ],
      ),
    );
  }
}

/// Los tres focos de escenario que derivan. La única capa que se mueve.
class _LightsPainter extends CustomPainter {
  _LightsPainter({required this.phase, required this.glow, required this.dark})
      : super(repaint: phase);

  /// Fase de la animación, 0 → 1 y vuelta a empezar.
  final ValueListenable<double> phase;

  /// Los tres colores de los focos, en orden.
  final List<Color> glow;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final a = phase.value * 2 * math.pi;
    final short = size.shortestSide;

    void light(Color color, double cx, double cy, double radius, double alpha) {
      final center = Offset(size.width * cx, size.height * cy);
      final rect = Rect.fromCircle(center: center, radius: radius);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 1],
        ).createShader(rect);
      canvas.drawRect(rect, paint);
    }

    // Tres focos en órbitas con periodos distintos: el conjunto no se repite
    // en todo el ciclo, así que el fondo respira.
    light(
      glow[0],
      0.18 + 0.12 * math.sin(a),
      0.10 + 0.09 * math.cos(a * 0.8),
      short * 0.78,
      dark ? 0.17 : 0.11,
    );
    light(
      glow[1],
      0.88 + 0.10 * math.sin(a * 0.7 + 1.2),
      0.80 + 0.10 * math.cos(a * 1.1),
      short * 0.72,
      dark ? 0.13 : 0.09,
    );
    light(
      glow[2],
      0.66 + 0.18 * math.sin(a * 1.3 + 2.4),
      0.34 + 0.15 * math.cos(a * 0.6 + 0.5),
      short * 0.62,
      dark ? 0.10 : 0.07,
    );
  }

  /// La fase ya dispara el repintado por [CustomPainter.repaint]; aquí solo
  /// queda reaccionar a un cambio de paleta (de instrumento o de tema).
  @override
  bool shouldRepaint(covariant _LightsPainter old) =>
      old.dark != dark || !listEquals(old.glow, glow);
}

/// Cuerdas y marca de agua: la capa que nunca se mueve.
class _TexturePainter extends CustomPainter {
  const _TexturePainter({required this.texture});

  /// Color de las cuerdas y la marca de agua.
  final Color texture;

  @override
  void paint(Canvas canvas, Size size) {
    _paintStrings(canvas, size);
    _paintWatermark(canvas, size);
  }

  /// Seis cuerdas verticales que se desvanecen hacia abajo.
  void _paintStrings(Canvas canvas, Size size) {
    final color = texture;
    final paint = Paint()
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(Offset.zero & size);

    const count = 6;
    for (var i = 0; i < count; i++) {
      final x = size.width * (i + 0.5) / count;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  /// El motivo del logo (el Fa con cejilla) como marca de agua
  /// grande, girada, en la esquina inferior derecha.
  void _paintWatermark(Canvas canvas, Size size) {
    final base = texture;
    final color = base.withValues(alpha: base.a * 1.6);
    final side = size.shortestSide * 0.62;

    canvas.save();
    canvas.translate(size.width * 0.80, size.height * 0.88);
    canvas.rotate(-0.14);

    final inner = Rect.fromCenter(
      center: Offset.zero,
      width: side * 0.72,
      height: side * 0.72,
    );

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

    final line = Paint()
      ..color = color
      ..strokeWidth = side * 0.018
      ..strokeCap = StrokeCap.round;

    for (final x in xs) {
      canvas.drawLine(Offset(x, inner.top), Offset(x, inner.bottom), line);
    }
    for (final y in ys) {
      canvas.drawLine(Offset(inner.left, y), Offset(inner.right, y), line);
    }

    final dot = Paint()..color = color;
    final r = side * 0.052;

    // La cejilla del Fa, igual que en el logotipo.
    canvas.drawLine(
      Offset(xs.first, ys[0]),
      Offset(xs.last, ys[0]),
      Paint()
        ..color = color
        ..strokeWidth = r * 1.9
        ..strokeCap = StrokeCap.round,
    );
    for (final c in [
      Offset(xs[3], ys[1]),
      Offset(xs[1], ys[2]),
      Offset(xs[2], ys[2]),
    ]) {
      canvas.drawCircle(c, r, dot);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TexturePainter old) => old.texture != texture;
}
