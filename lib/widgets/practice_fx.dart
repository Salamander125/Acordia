import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/quips.dart';
import '../theme/app_theme.dart';

/// Algo que acaba de pasar y hay que celebrar (o lamentar) en pantalla.
class FxEvent {
  const FxEvent({required this.good, required this.intensity});

  /// `true` si el acorde se dio por tocado; `false` si se agotó el tiempo.
  final bool good;

  /// Cuánto se celebra, de 0 a 1: manda en el número de partículas y en la
  /// fuerza del destello.
  final double intensity;
}

/// La capa de fuegos artificiales de la práctica: un destello de color en los
/// bordes, una onda expansiva y una lluvia de partículas (puntos, chispas y
/// notas) desde el centro.
///
/// Se dispara cambiando [id]: cada valor nuevo genera partículas nuevas y
/// reinicia la animación. Como todo va con un [AnimationController], no deja
/// temporizadores sueltos y se limpia solo.
class PracticeFxLayer extends StatefulWidget {
  const PracticeFxLayer({super.key, required this.id, required this.event});

  final int id;
  final FxEvent? event;

  @override
  State<PracticeFxLayer> createState() => _PracticeFxLayerState();
}

class _PracticeFxLayerState extends State<PracticeFxLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final math.Random _rng = math.Random();
  List<_Particle> _particles = const [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    if (widget.event != null) _fire();
  }

  @override
  void didUpdateWidget(covariant PracticeFxLayer old) {
    super.didUpdateWidget(old);
    if (widget.id != old.id && widget.event != null) _fire();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _fire() {
    final event = widget.event!;
    _particles = _spawn(event);
    _controller
      ..duration = Duration(milliseconds: event.good ? 1000 : 680)
      ..forward(from: 0);
  }

  List<_Particle> _spawn(FxEvent event) {
    final count = event.good ? (12 + 26 * event.intensity).round() : 10;
    final palette = event.good
        ? const [
            Color(0xFFFFC94D),
            Color(0xFFF5A524),
            Color(0xFFE8743C),
            Color(0xFFFFFFFF),
            AppTheme.teal,
          ]
        : const [
            Color(0xFFFF6B6B),
            Color(0xFFC2410C),
            Color(0xFF8A7667),
          ];

    return List.generate(count, (i) {
      // Si va bien sale disparado en todas direcciones; si va mal, cae.
      final angle = event.good
          ? _rng.nextDouble() * 2 * math.pi
          : math.pi / 2 + (_rng.nextDouble() - 0.5) * 1.6;
      return _Particle(
        angle: angle,
        speed: (event.good ? 0.45 : 0.22) + _rng.nextDouble() * 0.75,
        size: 3 + _rng.nextDouble() * (event.good ? 6 : 4),
        spin: (_rng.nextDouble() - 0.5) * 7,
        delay: _rng.nextDouble() * 0.12,
        kind: event.good ? _rng.nextInt(3) : _rng.nextInt(2),
        color: palette[_rng.nextInt(palette.length)],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    if (event == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;

    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _FxPainter(
              t: _controller.value,
              particles: _particles,
              event: event,
              flashColor: event.good ? scheme.primary : scheme.error,
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.spin,
    required this.delay,
    required this.kind,
    required this.color,
  });

  final double angle;
  final double speed;
  final double size;
  final double spin;
  final double delay;

  /// 0 punto, 1 chispa, 2 nota musical.
  final int kind;
  final Color color;
}

class _FxPainter extends CustomPainter {
  _FxPainter({
    required this.t,
    required this.particles,
    required this.event,
    required this.flashColor,
  });

  final double t;
  final List<_Particle> particles;
  final FxEvent event;
  final Color flashColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final rect = Offset.zero & size;
    final center = Offset(size.width / 2, size.height * 0.46);
    final reach = size.shortestSide * 0.55;

    _paintFlash(canvas, rect);
    if (event.good) _paintShockwave(canvas, center, reach);

    for (final p in particles) {
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;

      final eased = Curves.easeOutCubic.transform(local);
      final gravity = event.good ? 0.45 : 1.3;
      final offset = Offset(
            math.cos(p.angle),
            math.sin(p.angle),
          ) *
          (p.speed * reach * eased);
      final pos = center +
          offset +
          Offset(0, gravity * reach * 0.5 * local * local);

      final fade = (1 - local * local).clamp(0.0, 1.0);
      final paint = Paint()..color = p.color.withValues(alpha: fade);
      final scale = 1 - 0.35 * local;

      switch (p.kind) {
        case 0:
          canvas.drawCircle(pos, p.size * scale, paint);
        case 1:
          final dir = Offset(math.cos(p.angle), math.sin(p.angle));
          canvas.drawLine(
            pos,
            pos + dir * p.size * 2.6 * scale,
            paint
              ..strokeWidth = p.size * 0.5
              ..strokeCap = StrokeCap.round,
          );
        default:
          _paintNote(canvas, pos, p, scale, fade, local);
      }
    }
  }

  /// Un destello de color que entra por los bordes, sin tapar el centro.
  void _paintFlash(Canvas canvas, Rect rect) {
    final fade = (1 - t / 0.45).clamp(0.0, 1.0);
    if (fade <= 0) return;
    final strength = (event.good ? 0.26 : 0.34) * fade;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 0.95,
          colors: [
            flashColor.withValues(alpha: 0),
            flashColor.withValues(alpha: strength),
          ],
          stops: const [0.45, 1],
        ).createShader(rect),
    );
  }

  /// Onda expansiva desde el centro de la tarjeta.
  void _paintShockwave(Canvas canvas, Offset center, double reach) {
    final wave = Curves.easeOutCubic.transform((t / 0.6).clamp(0.0, 1.0));
    if (wave >= 1) return;
    canvas.drawCircle(
      center,
      reach * 0.25 + reach * 0.85 * wave,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 * (1 - wave)
        ..color = flashColor.withValues(alpha: 0.42 * (1 - wave)),
    );
  }

  /// Una nota musical sencilla: cabeza inclinada y plica.
  void _paintNote(
    Canvas canvas,
    Offset pos,
    _Particle p,
    double scale,
    double fade,
    double local,
  ) {
    final r = p.size * 1.15 * scale;
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(p.spin * local);
    final paint = Paint()..color = p.color.withValues(alpha: fade);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 2.1, height: r * 1.5),
      paint,
    );
    canvas.drawLine(
      Offset(r * 0.95, 0),
      Offset(r * 0.95, -r * 3.1),
      paint
        ..strokeWidth = r * 0.42
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FxPainter old) =>
      old.t != t || old.particles != particles;
}

// =============================================================================
// Bocadillo de comentarios
// =============================================================================

/// El bocadillo donde la app suelta sus comentarios: entra con un rebote,
/// aguanta un momento y se va hacia arriba desvaneciéndose.
///
/// Igual que la capa de efectos, se dispara cambiando [id].
class QuipBubble extends StatefulWidget {
  const QuipBubble({
    super.key,
    required this.id,
    required this.quip,
    this.height = 46,
  });

  final int id;
  final Quip? quip;

  /// Altura reservada, para que nada salte cuando no hay comentario.
  final double height;

  @override
  State<QuipBubble> createState() => _QuipBubbleState();
}

class _QuipBubbleState extends State<QuipBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Quip? _shown;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    if (widget.quip != null) _show(widget.quip!);
  }

  @override
  void didUpdateWidget(covariant QuipBubble old) {
    super.didUpdateWidget(old);
    if (widget.id != old.id && widget.quip != null) _show(widget.quip!);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _show(Quip quip) {
    setState(() => _shown = quip);
    _controller.forward(from: 0);
  }

  Color _color(ColorScheme scheme, QuipMood mood) {
    switch (mood) {
      case QuipMood.celebra:
        return AppTheme.amber;
      case QuipMood.anima:
        return AppTheme.teal;
      case QuipMood.pica:
        return AppTheme.copper;
      case QuipMood.info:
        return scheme.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quip = _shown;

    return SizedBox(
      height: widget.height,
      child: quip == null
          ? null
          : Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final t = _controller.value;
                  // Entra rebotando, aguanta y se va hacia arriba.
                  final enter =
                      Curves.elasticOut.transform((t / 0.16).clamp(0.0, 1.0));
                  final leave =
                      Curves.easeIn.transform(((t - 0.72) / 0.28).clamp(0.0, 1.0));
                  if (t >= 1) return const SizedBox.shrink();
                  return Opacity(
                    opacity: (1 - leave).clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, -16 * leave),
                      child: Transform.scale(scale: 0.6 + 0.4 * enter, child: child),
                    ),
                  );
                },
                child: _bubble(context, theme, quip),
              ),
            ),
    );
  }

  Widget _bubble(BuildContext context, ThemeData theme, Quip quip) {
    final color = _color(theme.colorScheme, quip.mood);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          color.withValues(alpha: 0.16),
          theme.colorScheme.surfaceContainerLow,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.55), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Text(
        quip.text,
        textAlign: TextAlign.center,
        style: theme.textTheme.labelLarge?.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// =============================================================================
// Racha
// =============================================================================

/// Contador de racha: aparece a partir de dos seguidos, pega un salto cada vez
/// que sube y se va calentando de color conforme crece.
class StreakPill extends StatelessWidget {
  const StreakPill({super.key, required this.streak});

  final int streak;

  Color _heat() {
    if (streak >= 10) return const Color(0xFFFF5C3B);
    if (streak >= 5) return AppTheme.copper;
    return AppTheme.amber;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visible = streak >= 2;
    final color = _heat();

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: visible ? 1 : 0,
      child: TweenAnimationBuilder<double>(
        key: ValueKey(streak),
        tween: Tween(begin: visible ? 1.35 : 1.0, end: 1),
        duration: const Duration(milliseconds: 460),
        curve: Curves.elasticOut,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: color.withValues(alpha: 0.6), width: 1.5),
            boxShadow: streak >= 5
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 16,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.local_fire_department_rounded, size: 17, color: color),
              const SizedBox(width: 5),
              Text(
                '$streak',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Envoltorio que hace **reaccionar** a lo que tiene dentro: un saltito cuando
/// la cosa va bien y un temblor cuando va mal. Se dispara cambiando [id].
class ReactionBox extends StatefulWidget {
  const ReactionBox({
    super.key,
    required this.id,
    required this.good,
    required this.child,
  });

  final int id;
  final bool good;
  final Widget child;

  @override
  State<ReactionBox> createState() => _ReactionBoxState();
}

class _ReactionBoxState extends State<ReactionBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
  }

  @override
  void didUpdateWidget(covariant ReactionBox old) {
    super.didUpdateWidget(old);
    if (widget.id != old.id && widget.id > 0) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        if (t == 0 || t == 1) return child!;
        if (widget.good) {
          // Un rebote corto que crece y vuelve.
          return Transform.scale(scale: 1 + 0.045 * math.sin(math.pi * t), child: child);
        }
        // Temblor que se va apagando.
        final dx = math.sin(t * math.pi * 5) * 11 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}
