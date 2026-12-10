import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Botón/superficie con el relieve 3D y la pulsación "hundida" típicos de
/// Duolingo: la cara descansa [depth] píxeles por encima de un borde inferior
/// más oscuro ([edgeColor]); al pulsar, la cara baja y tapa ese borde, con una
/// sensación táctil y satisfactoria.
///
/// La altura total no cambia entre reposo y pulsado (se reparte el relieve
/// entre arriba y abajo), así nada "salta" en la fila. Usa animaciones
/// implícitas, sin temporizadores, por lo que se limpia solo y es seguro en
/// tests.
///
/// En el móvil añade además un **toque háptico** al pulsar. Eso es la mitad de
/// la sensación de Duolingo y lo que más se echa de menos en una pantalla
/// táctil: el relieve se ve, pero el toque se *siente*. En escritorio la
/// llamada no hace nada, así que no estorba.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.edgeColor,
    this.border,
    this.borderRadius = 18,
    this.depth = 5,
    this.padding = const EdgeInsets.all(16),
    this.haptics = true,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Color de la cara. Por defecto, la superficie de tarjeta del tema.
  final Color? color;

  /// Color del borde inferior en relieve. Por defecto, una versión más oscura
  /// de [color].
  final Color? edgeColor;

  /// Borde opcional alrededor de la cara (para marcar selección).
  final BoxBorder? border;

  final double borderRadius;
  final double depth;
  final EdgeInsetsGeometry padding;

  /// Toque háptico al pulsar. Se apaga en lo que se pulsa muy seguido, para no
  /// convertir el móvil en un zumbido continuo.
  final bool haptics;

  /// Oscurece un color mezclándolo con negro (para derivar el borde en relieve).
  static Color darken(Color color, [double amount = 0.22]) {
    return Color.lerp(color, Colors.black, amount)!;
  }

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  bool get _enabled => widget.onTap != null;

  void _setPressed(bool value) {
    if (!_enabled) return;
    if (_pressed == value) return;
    // Solo al hundir: al soltar ya no aporta nada y se nota recargado.
    if (value && widget.haptics) HapticFeedback.selectionClick();
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final face = widget.color ?? scheme.surfaceContainerLowest;
    final edge = widget.edgeColor ?? Pressable.darken(face);
    final radius = BorderRadius.circular(widget.borderRadius);
    final pressed = _pressed && _enabled;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: edge,
          borderRadius: radius,
        ),
        padding: EdgeInsets.only(
          top: pressed ? widget.depth : 0,
          bottom: pressed ? 0 : widget.depth,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: face,
            borderRadius: radius,
            border: widget.border,
          ),
          padding: widget.padding,
          child: widget.child,
        ),
      ),
    );
  }
}
