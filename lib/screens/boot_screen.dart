import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/brand_mark.dart';
import 'home_screen.dart';

/// La primera cara que ve el usuario: el logo se dibuja solo sobre el fondo de
/// la sala de ensayo, entra el nombre, entra el lema y la pantalla cede el
/// paso a la app.
///
/// Es la carta de presentación de la marca, y además tapa el primer fotograma
/// (siempre el más caro). Un único [AnimationController] reparte los tiempos
/// con [Interval], así que no hay temporizadores sueltos.
class BootScreen extends StatefulWidget {
  const BootScreen({super.key});

  @override
  State<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends State<BootScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2300),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _done = true);
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Avance de un tramo con su curva, para encadenar entradas.
  double _at(double start, double end, {Curve curve = Curves.easeOutCubic}) {
    final raw = ((_controller.value - start) / (end - start)).clamp(0.0, 1.0);
    return curve.transform(raw);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 520),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: _done ? const HomeScreen() : _intro(context),
    );
  }

  Widget _intro(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final name = _at(0.30, 0.62);
              final tag = _at(0.46, 0.78);
              // El conjunto se aleja un pelín al final, como si la app
              // tomara el relevo.
              final leave = _at(0.90, 1.0, curve: Curves.easeIn);

              return Transform.scale(
                scale: 1 - 0.04 * leave,
                child: Opacity(
                  opacity: 1 - leave,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BrandMark(
                        size: 132,
                        progress: _at(0, 0.58, curve: Curves.linear),
                      ),
                      const SizedBox(height: 28),
                      Opacity(
                        opacity: name,
                        child: Transform.translate(
                          offset: Offset(0, (1 - name) * 14),
                          child: ShaderMask(
                            shaderCallback: (rect) => const LinearGradient(
                              colors: AppTheme.brandGradient,
                            ).createShader(rect),
                            child: Text(
                              AppTheme.appName,
                              style: theme.textTheme.displaySmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Opacity(
                        opacity: tag,
                        child: Transform.translate(
                          offset: Offset(0, (1 - tag) * 10),
                          child: Text(
                            AppTheme.tagline,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              letterSpacing: 2.4,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
