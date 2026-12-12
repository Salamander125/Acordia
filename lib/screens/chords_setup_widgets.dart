part of 'chords_setup_screen.dart';

// Widgets de presentacion del asistente, en su propio archivo para que
// chords_setup_screen.dart se quede con la logica del flujo. Es un `part`:
// comparte los imports e identificadores privados de la libreria, asi que
// las clases siguen siendo privadas y no cambia nada de fuera.

// =============================================================================
// Armazón de un paso
// =============================================================================

/// Encabezado + contenido de un paso, centrado y con un ancho máximo para que
/// en pantallas anchas no se estire sin control.
class _StepLayout extends StatelessWidget {
  const _StepLayout({
    required this.title,
    required this.subtitle,
    required this.child,
    this.maxWidth = 900,
    this.scrollable = true,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final double maxWidth;

  /// Con scroll, el contenido crece y la pantalla se desplaza (pasos de lista).
  /// Sin scroll, el contenido recibe la altura que queda y la llena: lo que
  /// necesita el paso de modos para paginar en horizontal sin scroll vertical.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final header = [
      Text(title, style: theme.textTheme.headlineMedium),
      const SizedBox(height: 6),
      Text(subtitle, style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          )),
      const SizedBox(height: 24),
    ];

    final body = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...header,
            if (scrollable) child else Expanded(child: child),
          ],
        ),
      ),
    );

    if (!scrollable) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
        child: body,
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
      child: body,
    );
  }
}

/// Rejilla de tarjetas de dos columnas que **pasa de página** en vez de hacer
/// scroll cuando no caben todas.
///
/// Con pocos modos es una sola página; cuando se multipliquen, el usuario
/// desliza entre páginas en lugar de arrastrar una lista infinita de tarjetas
/// grandes, que es más incómodo. Cada página mide sus celdas para que las dos
/// filas entren justas, sin scroll vertical dentro de la página.
class _PagedCardGrid extends StatefulWidget {
  const _PagedCardGrid({required this.cards});

  final List<Widget> cards;

  @override
  State<_PagedCardGrid> createState() => _PagedCardGridState();
}

class _PagedCardGridState extends State<_PagedCardGrid> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // Siempre una rejilla de 2×2: cuatro tarjetas por página, pase lo que pase.
    // Si no caben todas, se pasa de página. Cada página mide sus celdas para
    // que las cuatro entren justas sin scroll dentro de la página.
    const cols = 2;
    const rows = 2;
    const gap = 14.0;
    const perPage = cols * rows;
    final pageCount = (widget.cards.length / perPage).ceil();

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: pageCount,
            onPageChanged: (p) {
              setState(() => _page = p);
              HapticFeedback.selectionClick();
            },
            itemBuilder: (context, page) {
              final start = page * perPage;
              final items = widget.cards.sublist(
                start,
                math.min(start + perPage, widget.cards.length),
              );
              return LayoutBuilder(
                builder: (context, c) {
                  final cw = (c.maxWidth - gap * (cols - 1)) / cols;
                  // Un píxel de margen para que el redondeo nunca desborde la
                  // rejilla, que no hace scroll.
                  final ch = (c.maxHeight - gap * (rows - 1) - 1) / rows;
                  final ratio = ch > 0 ? cw / ch : 0.8;
                  return GridView.count(
                    crossAxisCount: cols,
                    childAspectRatio: ratio,
                    mainAxisSpacing: gap,
                    crossAxisSpacing: gap,
                    physics: const NeverScrollableScrollPhysics(),
                    children: items,
                  );
                },
              );
            },
          ),
        ),
        if (pageCount > 1)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < pageCount; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOut,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color:
                          i == _page ? scheme.primary : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Barra de progreso del flujo: tres hitos unidos por una línea que se va
/// tiñendo. Los ya hechos llevan un check y se puede volver a cualquiera.
class _StepBar extends StatelessWidget {
  const _StepBar({required this.current, required this.onTap});

  final int current;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // En un móvil los tres nombres no caben de ninguna manera: los
              // números se quedan en la barra y el nombre del paso en el que
              // estás baja debajo, que es el único que importa ahora mismo.
              final compact = constraints.maxWidth < 440;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < _Step.values.length; i++) ...[
                        _StepDot(
                          index: i,
                          label: _Step.values[i].label,
                          showLabel: !compact,
                          state: i < current
                              ? _DotState.done
                              : i == current
                                  ? _DotState.current
                                  : _DotState.todo,
                          onTap: () => onTap(i),
                        ),
                        if (i != _Step.values.length - 1)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 280),
                                height: 2,
                                color: i < current
                                    ? scheme.primary.withValues(alpha: 0.7)
                                    : scheme.outlineVariant,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                  if (compact) ...[
                    const SizedBox(height: 10),
                    // Cambia con una disolución corta, para que se note que
                    // has pasado de paso sin dar un salto brusco.
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: Text(
                        _Step.values[current].label,
                        key: ValueKey(current),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

enum _DotState { done, current, todo }

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.index,
    required this.label,
    required this.state,
    required this.onTap,
    this.showLabel = true,
  });

  final int index;
  final String label;
  final _DotState state;
  final VoidCallback onTap;

  /// En móvil se apaga: el nombre del paso se muestra una sola vez debajo.
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final active = state != _DotState.todo;
    final color = active ? scheme.primary : scheme.onSurfaceVariant;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        // Sin etiqueta el punto se queda pequeño para un dedo, así que el
        // relleno vertical compensa hasta los 48 px de zona de toque.
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: showLabel ? 6 : 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: state == _DotState.current
                    ? scheme.primary
                    : Colors.transparent,
                border: Border.all(
                  color: active ? scheme.primary : scheme.outlineVariant,
                  width: 2,
                ),
              ),
              child: state == _DotState.done
                  ? Icon(Icons.check_rounded, size: 16, color: scheme.primary)
                  : Text(
                      '${index + 1}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: state == _DotState.current
                            ? scheme.onPrimary
                            : scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
            if (showLabel) ...[
              const SizedBox(width: 9),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: state == _DotState.current
                      ? FontWeight.w800
                      : FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pie del flujo: atrás a la izquierda y, a la derecha, "Siguiente" o el botón
/// grande de "Empezar" con el recuento encima.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.step,
    required this.count,
    required this.onBack,
    required this.onNext,
    required this.onStart,
  });

  final int step;
  final int count;
  final VoidCallback? onBack;
  final VoidCallback onNext;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final last = step == _Step.values.length - 1;
    final canStart = onStart != null;

    final back = onBack == null
        ? const SizedBox(width: 108)
        : SizedBox(
            width: 108,
            child: Pressable(
              onTap: onBack,
              depth: 4,
              borderRadius: 14,
              color: scheme.surfaceContainerLow,
              border: Border.all(color: scheme.outlineVariant, width: 1),
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.arrow_back_rounded,
                      size: 18, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text('Atrás', style: theme.textTheme.labelLarge),
                ],
              ),
            ),
          );

    final primary = last
        ? Pressable(
            onTap: onStart,
            depth: canStart ? 6 : 0,
            borderRadius: 16,
            color: canStart ? scheme.primary : scheme.surfaceContainerHigh,
            edgeColor:
                canStart ? Pressable.darken(scheme.primary, 0.32) : null,
            padding: const EdgeInsets.symmetric(vertical: 17),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.play_arrow_rounded,
                  color: canStart ? scheme.onPrimary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                // Flexible, no Text suelto: en una pantalla estrecha el rótulo
                // se recorta antes que reventar la fila.
                Flexible(
                  child: Text(
                  'Empezar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    letterSpacing: 0.2,
                    color:
                        canStart ? scheme.onPrimary : scheme.onSurfaceVariant,
                  ),
                  ),
                ),
              ],
            ),
          )
        : Pressable(
            onTap: onNext,
            depth: 5,
            borderRadius: 14,
            color: scheme.primary,
            edgeColor: Pressable.darken(scheme.primary, 0.32),
            // 26 px de relleno a cada lado se comen el ancho cuando el botón
            // se estira en un móvil; 18 deja sitio y se sigue viendo holgado.
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Flexible por si el usuario tiene el tamaño de letra del
                // sistema muy grande: el rótulo se recorta, no rompe la fila.
                Flexible(
                  child: Text(
                    'Siguiente',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.arrow_forward_rounded,
                    size: 18, color: scheme.onPrimary),
              ],
            ),
          );

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
        decoration: BoxDecoration(
          color: scheme.surface.withValues(alpha: 0.72),
          border: Border(
            top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (last) ...[
                  Text(
                    count == 0
                        ? 'Elige al menos un nivel con acordes.'
                        : '$count acordes en tu selección',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                LayoutBuilder(
                  builder: (context, constraints) {
                    // "Atrás" son 108 px fijos y el otro botón va a su ancho
                    // natural: juntos no caben en un móvil. En estrecho el
                    // principal se estira, que además es lo que uno quiere
                    // tener debajo del pulgar.
                    final estirar = last || constraints.maxWidth < 420;
                    return Row(
                      children: [
                        back,
                        const SizedBox(width: 14),
                        if (estirar)
                          Expanded(child: primary)
                        else ...[
                          const Spacer(),
                          primary,
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Tarjetas
// =============================================================================

/// Marca de selección redonda, con rebote al aparecer.
/// Tarjeta grande de instrumento, con el número de acordes disponibles.
class _InstrumentCard extends StatelessWidget {
  const _InstrumentCard({
    required this.label,
    required this.icon,
    required this.detail,
    required this.skin,
    required this.selected,
    this.available,
    this.onTap,
    this.comingSoon = false,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final String detail;

  /// El color propio del instrumento: tiñe la tarjeta entera, no solo el icono.
  final InstrumentSkin skin;

  final bool selected;

  /// Acordes disponibles. Nulo en los que aún no existen (muestran "Pronto").
  final int? available;

  /// Nulo = deshabilitada (un instrumento que todavía no se puede elegir).
  final VoidCallback? onTap;

  /// Un instrumento de los principales que aún no está: se ve, con su color,
  /// pero apagado y marcado "Pronto".
  final bool comingSoon;

  /// Compacta: para la rejilla de dos columnas del móvil.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final iconSide = compact ? 46.0 : 76.0;
    final iconBox = Container(
      width: iconSide,
      height: iconSide,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: skin.gradient,
        ),
        borderRadius: BorderRadius.circular(compact ? 16 : 24),
        boxShadow: [
          BoxShadow(
            color: skin.base.withValues(alpha: 0.38),
            blurRadius: compact ? 12 : 20,
            offset: Offset(0, compact ? 5 : 8),
          ),
        ],
      ),
      child: Icon(icon, size: compact ? 24 : 38, color: skin.onBase),
    );

    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: comingSoon
            ? scheme.surfaceContainerHigh
            : (selected ? skin.base.withValues(alpha: 0.18) : scheme.surfaceContainerHigh),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        comingSoon ? 'Pronto' : '$available acordes',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelMedium?.copyWith(
          color: selected && !comingSoon ? skin.base : scheme.onSurfaceVariant,
        ),
      ),
    );

    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        iconBox,
        SizedBox(height: compact ? 10 : 16),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: compact ? theme.textTheme.titleMedium : theme.textTheme.headlineSmall,
        ),
        // La frase descriptiva solo en grande; en compacto cansa y no cabe.
        if (!compact) ...[
          const SizedBox(height: 6),
          Text(detail, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        ],
        SizedBox(height: compact ? 8 : 14),
        pill,
      ],
    );

    return SelectableCard(
      selected: selected,
      onTap: onTap,
      accent: skin.base,
      depth: 6,
      borderRadius: compact ? 20 : 22,
      tintAmount: 0.14,
      edgeDarken: 0.42,
      padding: compact
          ? const EdgeInsets.fromLTRB(10, 10, 10, 10)
          : const EdgeInsets.fromLTRB(22, 26, 22, 22),
      child: Opacity(
        opacity: comingSoon ? 0.55 : 1,
        child: compact
            // La tarjeta se dibuja a un ancho fijo y se escala para caber en su
            // celda: así los cuatro entran en 2×2 sin scroll por pequeña que sea
            // la pantalla (o por grande que tenga el usuario la letra), en vez
            // de desbordar. El tilde sobra en compacto: el borde y el tinte ya
            // dicen cuál está elegido.
            ? Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(width: 150, child: content),
                ),
              )
            // El contenido es el hijo sin posicionar: él da el tamaño al Stack
            // (y con él la altura intrínseca que necesita la fila de escritorio);
            // el tilde va encima, en la esquina.
            : Stack(
                children: [
                  content,
                  if (!comingSoon)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: SelectionCheck(
                          selected: selected, size: 24, color: skin.base),
                    ),
                ],
              ),
      ),
    );
  }
}

/// El degradado propio de cada modo, compartido por la tarjeta y la ficha que
/// se despliega al tocarla.
const Map<PracticeMode, List<Color>> _modeGradients = {
  PracticeMode.descubrimiento: AppTheme.coolGradient,
  PracticeMode.contrarreloj: [Color(0xFFFFC94D), Color(0xFFF5A524)],
  PracticeMode.hastaAcertar: [Color(0xFFE8743C), Color(0xFFC2410C)],
};

const Map<PracticeMode, IconData> _modeDetailIcons = {
  PracticeMode.descubrimiento: Icons.explore_rounded,
  PracticeMode.contrarreloj: Icons.timer_rounded,
  PracticeMode.hastaAcertar: Icons.verified_rounded,
};

/// Tarjeta de modo de práctica, con ilustración propia arriba: la carta que
/// tocas para desplegar su descripción y decidir si te quedas con ella.
class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.mode,
    required this.selected,
    required this.detail,
    required this.onTap,
    this.compact = false,
  });

  final PracticeMode mode;
  final bool selected;
  final String detail;
  final VoidCallback onTap;

  /// Compacta: para la rejilla de dos columnas del móvil. La ilustración se
  /// reescala y la tarjeta se queda solo con su ilustración y su nombre.
  final bool compact;

  /// La ilustración con su insignia "ELEGIDO": el mismo motivo a los dos
  /// tamaños, solo cambia la caja donde vive (alta fija o la que sobra).
  Widget _art(ThemeData theme, List<Color> gradient) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _ModeArtPainter(mode: mode, colors: gradient),
          ),
        ),
        Positioned(
          top: compact ? 8 : 12,
          right: compact ? 8 : 12,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 260),
            curve: Curves.elasticOut,
            scale: selected ? 1 : 0,
            child: Container(
              padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 10, vertical: compact ? 3 : 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'ELEGIDO',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: compact ? 9 : null,
                  color: gradient.last,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final gradient = _modeGradients[mode]!;

    final inner = ClipRRect(
        borderRadius: BorderRadius.circular(compact ? 17 : 19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: compact ? 92 : 132, child: _art(theme, gradient)),
            Padding(
              padding: compact
                  ? const EdgeInsets.fromLTRB(12, 10, 12, 12)
                  : const EdgeInsets.fromLTRB(18, 16, 18, 18),
              // En compacto, solo el nombre: la descripción y el detalle se ven
              // al tocar la tarjeta, cuando se despliega la ficha para decidir.
              child: compact
                  ? Text(
                      mode.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleSmall,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          mode.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          mode.description,
                          style:
                              theme.textTheme.bodySmall?.copyWith(height: 1.35),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Icon(_modeDetailIcons[mode],
                                size: 15, color: gradient.last),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                detail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ],
        ),
      );

    return SelectableCard(
      selected: selected,
      onTap: onTap,
      depth: 6,
      borderRadius: compact ? 20 : 22,
      tintAmount: 0.08,
      padding: EdgeInsets.zero,
      // En compacto la tarjeta se dibuja a un ancho fijo y se escala para caber
      // en su celda: cuatro en 2×2 sin scroll, caiga lo que caiga la pantalla.
      child: compact
          ? Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(width: 168, child: inner),
              ),
            )
          : inner,
    );
  }
}

/// Versión ligera de un modo, para el que pesa menos (descubrimiento): una fila
/// con su icono, su nombre y de qué va. Sin la ilustración grande de los retos,
/// a propósito. Al tocarla despliega la misma ficha para decidir.
class _ModeMini extends StatelessWidget {
  const _ModeMini({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final PracticeMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SelectableCard(
      selected: selected,
      onTap: onTap,
      depth: 4,
      borderRadius: 16,
      edgeDarken: 0.36,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(_modeDetailIcons[mode], color: scheme.primary, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(mode.label, style: theme.textTheme.titleSmall),
                const SizedBox(height: 3),
                Text(
                  mode.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SelectionCheck(selected: selected, size: 24),
        ],
      ),
    );
  }
}

/// La ficha que se despliega al tocar un modo: su ilustración, la descripción
/// completa y el botón para quedarse con él. Así no se elige a ciegas de un
/// toque: ves qué hace cada modo y entonces decides.
class _ModePreviewSheet extends StatelessWidget {
  const _ModePreviewSheet({
    required this.mode,
    required this.detail,
    required this.onChoose,
  });

  final PracticeMode mode;
  final String detail;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final gradient = _modeGradients[mode]!;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 120,
                child: CustomPaint(
                  painter: _ModeArtPainter(mode: mode, colors: gradient),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(mode.label, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              mode.description,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant, height: 1.4),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(_modeDetailIcons[mode], size: 16, color: gradient.last),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(detail, style: theme.textTheme.labelLarge),
                ),
              ],
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: onChoose,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Elegir este modo'),
            ),
          ],
        ),
      ),
    );
  }
}

/// La ilustración de cada modo: un degradado con un motivo propio dibujado
/// encima (brújula, reloj o diana), más la trama de cuerdas de la marca.
class _ModeArtPainter extends CustomPainter {
  _ModeArtPainter({required this.mode, required this.colors});

  final PracticeMode mode;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect),
    );

    // Trama de cuerdas, como en el fondo de la app.
    final strings = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 1.2;
    for (var i = 0; i < 6; i++) {
      final x = size.width * (i + 0.5) / 6;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), strings);
    }

    final center = Offset(size.width * 0.78, size.height * 0.56);
    final r = size.height * 0.40;

    switch (mode) {
      case PracticeMode.descubrimiento:
        _paintCompass(canvas, center, r);
      case PracticeMode.contrarreloj:
        _paintClock(canvas, center, r);
      case PracticeMode.hastaAcertar:
        _paintTarget(canvas, center, r);
    }
  }

  /// Ondas que se expanden y un rastro de puntos: explorar.
  void _paintCompass(Canvas canvas, Offset center, double r) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    for (var i = 0; i < 4; i++) {
      stroke.color = Colors.white.withValues(alpha: 0.26 - i * 0.05);
      canvas.drawCircle(center, r * (0.42 + i * 0.26), stroke);
    }
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.85);
    canvas.drawCircle(center, r * 0.16, dot);
    for (var i = 1; i <= 3; i++) {
      canvas.drawCircle(
        center.translate(-r * 0.75 * i, r * 0.30 * i),
        r * 0.085,
        Paint()..color = Colors.white.withValues(alpha: 0.38 - i * 0.07),
      );
    }
  }

  /// Un reloj con marcas y la aguja a media vuelta: el tiempo corriendo.
  void _paintClock(Canvas canvas, Offset center, double r) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Colors.white.withValues(alpha: 0.30);
    canvas.drawCircle(center, r, ring);

    final sweep = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.55);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -math.pi / 2,
      math.pi * 1.25,
      false,
      sweep,
    );

    final tick = Paint()
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.35);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final outer = center + Offset(math.cos(a), math.sin(a)) * (r * 1.22);
      final inner = center + Offset(math.cos(a), math.sin(a)) * (r * 1.10);
      canvas.drawLine(inner, outer, tick);
    }

    final hand = Paint()
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.9);
    canvas.drawLine(
      center,
      center + Offset(math.cos(-math.pi / 3), math.sin(-math.pi / 3)) * r * 0.78,
      hand,
    );
    canvas.drawCircle(center, r * 0.10, Paint()..color = Colors.white);
  }

  /// Una diana con el check dentro: no pasas hasta acertar.
  void _paintTarget(Canvas canvas, Offset center, double r) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;
    for (var i = 0; i < 3; i++) {
      stroke.color = Colors.white.withValues(alpha: 0.32 - i * 0.07);
      canvas.drawCircle(center, r * (1 - i * 0.28), stroke);
    }
    final check = Path()
      ..moveTo(center.dx - r * 0.30, center.dy)
      ..lineTo(center.dx - r * 0.07, center.dy + r * 0.24)
      ..lineTo(center.dx + r * 0.34, center.dy - r * 0.26);
    canvas.drawPath(
      check,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.95),
    );
  }

  @override
  bool shouldRepaint(covariant _ModeArtPainter old) =>
      old.mode != mode || old.colors != colors;
}

/// El dial de dificultad: una sola palanca que sube o baja el nivel y suma
/// acordes de poco en poco. Es cumulativo —el nivel elegido incluye todo lo
/// anterior—, así que la rampa es suave en vez de doblarse de golpe.
class _DialDificultad extends StatelessWidget {
  const _DialDificultad({
    required this.nivel,
    required this.maxNivel,
    required this.counts,
    required this.onChanged,
  });

  /// Nivel actual, 1..[maxNivel].
  final int nivel;
  final int maxNivel;

  /// Acordes acumulados en cada peldaño (índice 0 = nivel 1).
  final List<int> counts;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final info = nivel >= 1 && nivel <= nivelesDial.length
        ? nivelesDial[nivel - 1]
        : nivelesDial.first;
    final count = (nivel - 1) < counts.length ? counts[nivel - 1] : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Peldaños: barras que se llenan hasta el nivel elegido. Tócalas para
        // saltar directo a ese peldaño.
        Row(
          children: [
            for (var i = 1; i <= maxNivel; i++) ...[
              if (i > 1) const SizedBox(width: 6),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    height: 12,
                    decoration: BoxDecoration(
                      color: i <= nivel
                          ? scheme.primary
                          : scheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 18),
        // Tarjeta del nivel actual, con los botones − / + a los lados.
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              _DialBtn(
                icon: Icons.remove_rounded,
                onTap: nivel > 1 ? () => onChanged(nivel - 1) : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      count == 0
                          ? 'Nivel $nivel/$maxNivel'
                          : 'Nivel $nivel/$maxNivel · $count acordes',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(info.nombre, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      info.descripcion,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              _DialBtn(
                icon: Icons.add_rounded,
                onTap: nivel < maxNivel ? () => onChanged(nivel + 1) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Botón redondo − / + del dial. Deshabilitado (apagado) en los topes.
class _DialBtn extends StatelessWidget {
  const _DialBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final on = onTap != null;
    return Material(
      color: on
          ? scheme.primary.withValues(alpha: 0.14)
          : scheme.onSurface.withValues(alpha: 0.05),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 46,
          height: 46,
          child: Icon(
            icon,
            size: 26,
            color: on
                ? scheme.primary
                : scheme.onSurface.withValues(alpha: 0.3),
          ),
        ),
      ),
    );
  }
}

/// Opción de sí/no como tarjeta pulsable entera.
class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Pressable(
      onTap: () => onChanged(!value),
      depth: 4,
      borderRadius: 18,
      color: scheme.surfaceContainerLow,
      border: Border.all(
        color: value ? scheme.primary : scheme.outlineVariant,
        width: value ? 2 : 1,
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: value ? scheme.primary : scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IgnorePointer(child: Switch(value: value, onChanged: onChanged)),
        ],
      ),
    );
  }
}

/// Segundos por acorde (solo en contrarreloj).
class _SecondsCard extends StatelessWidget {
  const _SecondsCard({required this.seconds, required this.onChanged});

  final int seconds;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timer_rounded, size: 19, color: scheme.primary),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  'Tiempo por acorde',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$seconds s',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: scheme.primary,
                ),
              ),
            ],
          ),
          // Sin `label`: la burbuja que salía al arrastrar repetía el número
          // que ya se ve a la derecha, fijo. Un dato dos veces sobra.
          Slider(
            min: 3,
            max: 20,
            divisions: 17,
            value: seconds.toDouble(),
            onChanged: (v) => onChanged(v.round()),
          ),
        ],
      ),
    );
  }
}
