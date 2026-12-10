import 'package:flutter/material.dart';

/// Animación de entrada reutilizable: aparece con un fundido y un leve
/// desplazamiento hacia arriba. Admite un [delay] para encadenar entradas
/// escalonadas (varios elementos con retardos crecientes).
///
/// Usa un único [AnimationController] con una curva [Interval], así que no
/// programa temporizadores y se limpia solo al desmontarse (seguro en tests).
class FadeIn extends StatefulWidget {
  const FadeIn({
    super.key,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 430),
    this.offsetY = 18,
    required this.child,
  });

  final Duration delay;
  final Duration duration;
  final double offsetY;
  final Widget child;

  @override
  State<FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<FadeIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _t;

  @override
  void initState() {
    super.initState();
    final total = widget.delay + widget.duration;
    _controller = AnimationController(vsync: this, duration: total);
    final start = total.inMilliseconds == 0
        ? 0.0
        : (widget.delay.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    _t = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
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
      animation: _t,
      builder: (context, child) {
        return Opacity(
          opacity: _t.value,
          child: Transform.translate(
            offset: Offset(0, (1 - _t.value) * widget.offsetY),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
