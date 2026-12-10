import 'package:flutter/material.dart';

import 'pressable.dart';

/// Una tarjeta pulsable que se puede **elegir**: la pieza de la que salen todas
/// las tarjetas del asistente (instrumento, modo, familia de acordes, opción).
///
/// Antes cada una repetía la misma decoración a mano sobre [Pressable]: color
/// de fondo teñido al elegir, canto inferior oscurecido, borde que engorda y se
/// pinta del color de acento. Eran cuatro copias de lo mismo que había que
/// mantener a la vez. Aquí vive una sola vez, y las tarjetas solo ponen su
/// contenido y, si acaso, ajustan un parámetro.
///
/// El acento por defecto es el `primary` del tema. Como toda la pantalla va
/// teñida por el instrumento activo, eso ya es su color, sin pasar nada. La
/// única que lo sobrescribe es la tarjeta de instrumento: muestra los cuatro a
/// la vez, así que cada una pinta el suyo con [accent].
class SelectableCard extends StatelessWidget {
  const SelectableCard({
    super.key,
    required this.selected,
    required this.child,
    this.onTap,
    this.accent,
    this.depth = 5,
    this.borderRadius = 20,
    this.padding = const EdgeInsets.all(16),
    this.tintAmount = 0.12,
    this.edgeDarken = 0.38,
    this.selectedBorderWidth = 2.5,
    this.unselectedBorderWidth = 1,
  });

  final bool selected;
  final Widget child;
  final VoidCallback? onTap;

  /// Color de acento al elegir. Nulo → el `primary` del tema (ya teñido por el
  /// instrumento activo).
  final Color? accent;

  final double depth;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  /// Cuánto se tiñe el fondo hacia el acento al estar elegida.
  final double tintAmount;

  /// Cuánto se oscurece el acento para el canto inferior pulsable.
  final double edgeDarken;

  final double selectedBorderWidth;
  final double unselectedBorderWidth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final a = accent ?? scheme.primary;

    return Pressable(
      onTap: onTap,
      depth: depth,
      borderRadius: borderRadius,
      padding: padding,
      color: selected
          ? Color.lerp(scheme.surface, a, tintAmount)!
          : scheme.surfaceContainerLow,
      edgeColor: selected ? Pressable.darken(a, edgeDarken) : null,
      border: Border.all(
        color: selected ? a : scheme.outlineVariant,
        width: selected ? selectedBorderWidth : unselectedBorderWidth,
      ),
      child: child,
    );
  }
}

/// El círculo con el tilde que marca "elegido", con rebote al aparecer.
///
/// El color del tilde es el acento (por defecto el `primary` del tema); sobre él
/// el icono se pinta claro u oscuro según su luminosidad, calculado y no a ojo,
/// porque las pieles de instrumento varían mucho de brillo.
class SelectionCheck extends StatelessWidget {
  const SelectionCheck({super.key, required this.selected, this.size = 28, this.color});

  final bool selected;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tick = color ?? scheme.primary;
    final onTick = ThemeData.estimateBrightnessForColor(tick) == Brightness.dark
        ? Colors.white
        : const Color(0xFF2B1700);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: selected ? tick : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? tick : scheme.outlineVariant,
          width: 2,
        ),
      ),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 240),
        curve: Curves.elasticOut,
        scale: selected ? 1 : 0,
        child: Icon(Icons.check_rounded, size: size * 0.6, color: onTick),
      ),
    );
  }
}
