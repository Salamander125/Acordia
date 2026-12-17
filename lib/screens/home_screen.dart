import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/brand_mark.dart';
import '../widgets/fade_in.dart';
import 'chords_setup_screen.dart';
import 'library_screen.dart';
import 'tuner_screen.dart';

/// Pantalla de inicio: la cara de la app y su **raíz de navegación**. Arriba la
/// marca y la racha; luego el **héroe** —entrenar acordes, que es la base de
/// Acordia y por eso manda en la pantalla—; más abajo las herramientas
/// (afinador, metrónomo…), más pequeñas porque pesan menos. El progreso cierra
/// la página, reservando ya su sitio para rachas y logros.
///
/// Cada acceso **empuja** su pantalla sobre esta (`Navigator.push`), así que se
/// va y se vuelve con el botón de atrás de siempre. Antes había una barra
/// inferior de secciones que repetía estos mismos accesos; sobraba.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// Abre una pantalla encima de la de inicio.
  static void abrir(BuildContext context, Widget pantalla) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => pantalla),
    );
  }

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
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
                children: [
                  // Cabecera: la marca a la izquierda, la racha a la derecha.
                  FadeIn(
                    child: Row(
                      children: [
                        const Expanded(
                          child: BrandLockup(
                            markSize: 46,
                            animateMark: true,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const _StreakChip(dias: 0),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  FadeIn(
                    delay: const Duration(milliseconds: 110),
                    child: Text(
                      '${greeting(DateTime.now())},',
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FadeIn(
                    delay: const Duration(milliseconds: 170),
                    child: Text(
                      '¿Qué practicamos hoy?',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  // El héroe: lo primero y lo más grande, porque practicar
                  // acordes es a lo que vienes.
                  FadeIn(
                    delay: const Duration(milliseconds: 240),
                    child: _HeroCard(
                      icon: Icons.grid_view_rounded,
                      title: 'A tocar acordes',
                      subtitle:
                          'Te los voy sacando y tú los colocas. El corazón de Acordia.',
                      cta: 'Practicar',
                      gradient: AppTheme.brandGradient,
                      onTap: () =>
                          abrir(context, const ChordsSetupScreen()),
                    ),
                  ),
                  const SizedBox(height: 26),
                  FadeIn(
                    delay: const Duration(milliseconds: 300),
                    child: _ActionCard(
                      icon: Icons.library_music_rounded,
                      title: 'Tus canciones',
                      subtitle: 'Lo que quieres aprender, apuntado.',
                      onTap: () => abrir(context, const LibraryScreen()),
                    ),
                  ),
                  const SizedBox(height: 26),
                  const FadeIn(
                    delay: Duration(milliseconds: 360),
                    child: _SectionLabel('Herramientas'),
                  ),
                  const SizedBox(height: 12),
                  FadeIn(
                    delay: const Duration(milliseconds: 390),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ToolCard(
                            icon: Icons.graphic_eq_rounded,
                            label: 'Afinador',
                            gradient: AppTheme.toolSkin.gradient,
                            onTap: () => abrir(context, const TunerScreen()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: _ToolCard(
                            icon: Icons.av_timer_rounded,
                            label: 'Metrónomo',
                            soon: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  const FadeIn(
                    delay: Duration(milliseconds: 450),
                    child: _ActionCard(
                      icon: Icons.emoji_events_rounded,
                      title: 'Tus logros',
                      subtitle: 'Rachas, medallas y lo que llevas tocado. Muy pronto.',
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

/// La pastilla de la racha, arriba a la derecha. De momento es un marcador de
/// sitio (a cero): cuando entre la persistencia (Árbol 4) contará los días
/// seguidos de práctica. Ya ocupa su hueco para no rehacer la cabecera luego.
class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.dias});

  final int dias;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_fire_department_rounded,
              size: 18, color: AppTheme.copper),
          const SizedBox(width: 6),
          Text(
            '$dias',
            style: theme.textTheme.titleSmall?.copyWith(
              color: AppTheme.copper,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rótulo de una sección ("Herramientas"), en minúscula de acento.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.titleSmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
      ),
    );
  }
}

/// La tarjeta protagonista: degradado a sangre, texto en blanco y una pastilla
/// de llamada a la acción. Pesa mucho más que las demás a propósito.
class _HeroCard extends StatefulWidget {
  const _HeroCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.gradient,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String cta;
  final List<Color> gradient;
  final VoidCallback onTap;

  @override
  State<_HeroCard> createState() => _HeroCardState();
}

class _HeroCardState extends State<_HeroCard> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed == v) return;
    if (v) HapticFeedback.selectionClick();
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final g = widget.gradient;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: widget.onTap,
            child: Ink(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: g,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: g.first.withValues(alpha: 0.42),
                    blurRadius: 26,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.subtitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.92),
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.cta,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: g.last,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Icon(Icons.play_arrow_rounded,
                                    size: 16, color: g.last),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(widget.icon,
                        size: 52, color: Colors.white.withValues(alpha: 0.92)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Herramienta: tarjeta compacta (icono + nombre). Pesa poco a propósito, y se
/// puede marcar "Pronto" para las que aún no están (el metrónomo).
class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.icon,
    required this.label,
    this.gradient,
    this.onTap,
    this.soon = false,
  });

  final IconData icon;
  final String label;
  final List<Color>? gradient;
  final VoidCallback? onTap;
  final bool soon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final disabled = soon || onTap == null;
    final g = gradient;

    return Opacity(
      opacity: disabled ? 0.55 : 1,
      child: Material(
        color: theme.brightness == Brightness.dark
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: disabled ? null : onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outlineVariant),
            ),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: g == null
                        ? null
                        : LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: g,
                          ),
                    color: g == null ? scheme.surfaceContainerHighest : null,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon,
                      size: 21,
                      color: g == null ? scheme.onSurfaceVariant : Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      if (soon)
                        Text(
                          'Pronto',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Acceso secundario (Canciones, Tu progreso): tarjeta en fila, con su color en
/// el icono. Menos peso que el héroe, más que una herramienta.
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
                              Text(widget.title,
                                  style: theme.textTheme.titleLarge),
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
