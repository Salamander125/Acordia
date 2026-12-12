import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/brand_mark.dart';
import '../widgets/fade_in.dart';
import 'chord_trainer_screen.dart';
import 'tuner_screen.dart';

/// Pantalla de inicio: la cara de la app. La marca se dibuja a sí misma, un
/// saludo según la hora del día le da un tono cercano y debajo están los
/// accesos a las secciones, cada uno con su propio color.
///
/// [onOpenSection] cambia a la pestaña indicada (1 Acordes, 2 Canciones), que
/// gestiona el [HomeShell].
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenSection});

  final ValueChanged<int> onOpenSection;

  /// Saludo según la hora: lo que diría alguien al abrirte la sala.
  static String greeting(DateTime now) {
    final h = now.hour;
    if (h < 6) return 'De madrugada';
    if (h < 13) return 'Buenos días';
    if (h < 21) return 'Buenas tardes';
    return 'Buenas noches';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 28),
                children: [
                  const FadeIn(
                    child: BrandLockup(markSize: 62, animateMark: true),
                  ),
                  const SizedBox(height: 30),
                  FadeIn(
                    delay: const Duration(milliseconds: 110),
                    child: Text(
                      '${greeting(DateTime.now())},',
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                  const SizedBox(height: 6),
                  FadeIn(
                    delay: const Duration(milliseconds: 170),
                    child: Text(
                      '¿Qué practicamos hoy?',
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  FadeIn(
                    delay: const Duration(milliseconds: 240),
                    child: _ActionCard(
                      icon: Icons.grid_view_rounded,
                      title: 'Entrenador de acordes',
                      subtitle:
                          'Acordes al azar en guitarra y piano, con modos y filtros.',
                      gradient: AppTheme.brandGradient,
                      onTap: () => onOpenSection(1),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FadeIn(
                    delay: const Duration(milliseconds: 310),
                    child: _ActionCard(
                      icon: Icons.library_music_rounded,
                      title: 'Canciones',
                      subtitle:
                          'Tu biblioteca: enlaces, audio y notas de práctica.',
                      gradient: AppTheme.coolGradient,
                      onTap: () => onOpenSection(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FadeIn(
                    delay: const Duration(milliseconds: 380),
                    child: _ActionCard(
                      icon: Icons.graphic_eq_rounded,
                      title: 'Afinador',
                      subtitle: 'Afina de oído con el micro. En pruebas.',
                      gradient: AppTheme.toolSkin.gradient,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TunerScreen(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FadeIn(
                    delay: const Duration(milliseconds: 415),
                    child: _ActionCard(
                      icon: Icons.hearing_rounded,
                      title: 'Acordes al oído',
                      subtitle:
                          'Toca un acorde y lo valida con el micro. En pruebas.',
                      gradient: AppTheme.toolSkin.gradient,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ChordTrainerScreen(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const FadeIn(
                    delay: Duration(milliseconds: 450),
                    child: _ActionCard(
                      icon: Icons.insights_rounded,
                      title: 'Tu progreso',
                      subtitle: 'Estadísticas y rachas. Próximamente.',
                      enabled: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Acceso a una sección. En escritorio se eleva al pasar el ratón por encima y
/// su borde se tiñe del color de la sección.
class _ActionCard extends StatefulWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.gradient,
    this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color>? gradient;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard> {
  bool _hover = false;
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    if (value) HapticFeedback.selectionClick();
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final gradient = widget.gradient;
    final accent = gradient?.first ?? scheme.outline;
    // El ratón levanta la tarjeta; el dedo la hunde. En un móvil no hay hover,
    // así que sin esto la tarjeta no respondía a nada al tocarla.
    final lifted = (_hover || _pressed) && widget.enabled;

    return MouseRegion(
      cursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: AnimatedScale(
        scale: _pressed && widget.enabled ? 0.975 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, lifted ? -3 : 0, 0),
        decoration: BoxDecoration(
          color: theme.brightness == Brightness.dark
              ? scheme.surfaceContainerLow
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: lifted
                ? accent.withValues(alpha: 0.75)
                : scheme.outlineVariant,
            width: lifted ? 1.8 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: lifted
                  ? accent.withValues(alpha: 0.18)
                  : scheme.shadow.withValues(alpha: 0.06),
              blurRadius: lifted ? 22 : 10,
              offset: Offset(0, lifted ? 10 : 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: widget.enabled ? widget.onTap : null,
            child: Opacity(
              opacity: widget.enabled ? 1 : 0.5,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        gradient: gradient == null
                            ? null
                            : LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: gradient,
                              ),
                        color: gradient == null
                            ? scheme.surfaceContainerHighest
                            : null,
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Icon(
                        widget.icon,
                        size: 26,
                        color: gradient == null
                            ? scheme.onSurfaceVariant
                            : Colors.white,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.title, style: theme.textTheme.titleLarge),
                          const SizedBox(height: 4),
                          Text(
                            widget.subtitle,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (widget.enabled)
                      AnimatedSlide(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        offset: Offset(lifted ? 0.25 : 0, 0),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 20,
                          color: lifted ? accent : scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ),
        ),
      ),
    );
  }
}
