import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/chord.dart';
import '../models/practice.dart';
import '../services/chord_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/pressable.dart';
import 'chord_practice_screen.dart';

/// Configuración de la práctica, montada como **tres pasos** en vez de un
/// formulario largo: con qué tocas, qué modo juegas y con qué acordes.
///
/// Cada paso ocupa la pantalla entera con tarjetas grandes y elegibles —los
/// modos son tarjetas con su propia ilustración, como el selector de modos de
/// un juego— y la barra superior va marcando por dónde vas y deja volver.
class ChordsSetupScreen extends StatefulWidget {
  const ChordsSetupScreen({super.key, this.service});

  /// Servicio ya cargado. Si es `null` (uso normal en la app) la pantalla lo
  /// carga ella misma; inyectarlo permite probarla sin tocar los assets.
  final ChordService? service;

  @override
  State<ChordsSetupScreen> createState() => _ChordsSetupScreenState();
}

/// Los tres pasos, con el rótulo que sale en la barra de progreso.
enum _Step {
  instrumento('Instrumento'),
  modo('Modo'),
  acordes('Qué acordes');

  const _Step(this.label);
  final String label;
}

class _ChordsSetupScreenState extends State<ChordsSetupScreen> {
  ChordService? _service;
  String? _error;
  PracticeSettings _settings = const PracticeSettings();

  int _step = 0;

  /// Hacia dónde va la transición (adelante o atrás).
  bool _forward = true;

  // Caché de los recuentos por categoría: solo cambian al cambiar de
  // instrumento o al activar la cejilla.
  Map<ChordCategory, int>? _countCache;
  String? _countKey;

  @override
  void initState() {
    super.initState();
    if (widget.service != null) {
      _service = widget.service;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final service = await ChordService.load();
      if (!mounted) return;
      setState(() => _service = service);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    }
  }

  bool get _isGuitar => _settings.instrument.isGuitar;

  int _countFor(Set<ChordCategory> categories, {bool? guitar}) {
    final service = _service;
    if (service == null) return 0;
    final isGuitar = guitar ?? _isGuitar;
    return service
        .practiceChords(
          categories: categories,
          guitar: isGuitar,
          onlyBarre: _settings.onlyBarre && isGuitar,
        )
        .length;
  }

  int get _matchCount => _countFor(_settings.categories);

  Map<ChordCategory, int> get _categoryCounts {
    final key = '${_settings.instrument}-${_settings.onlyBarre}';
    final cached = _countCache;
    if (cached != null && _countKey == key) return cached;
    final counts = {
      for (final category in ChordCategory.values)
        category: _countFor({category}),
    };
    _countKey = key;
    _countCache = counts;
    return counts;
  }

  void _goTo(int step, {bool forward = true}) {
    if (step == _step || step < 0 || step >= _Step.values.length) return;
    setState(() {
      _forward = forward;
      _step = step;
    });
  }

  void _next() => _goTo(_step + 1);
  void _back() => _goTo(_step - 1, forward: false);

  void _pick(void Function() change) {
    setState(change);
    _next();
  }

  void _toggleCategory(ChordCategory category) {
    final next = Set<ChordCategory>.from(_settings.categories);
    if (next.contains(category)) {
      next.remove(category);
    } else {
      next.add(category);
    }
    setState(() => _settings = _settings.copyWith(categories: next));
  }

  void _start() {
    final service = _service;
    if (service == null || _matchCount == 0) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChordPracticeScreen(
          service: service,
          settings: _settings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget content = _error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text('No se pudo cargar la base de acordes.\n$_error',
                  textAlign: TextAlign.center),
            ),
          )
        : _service == null
            ? const Center(child: CircularProgressIndicator())
            : _buildFlow(context);

    // El asistente se tiñe del instrumento elegido: en cuanto tocas una tarjeta
    // en el paso 1, todo —fondo, barra, acentos— pasa a su color, porque cambia
    // el Theme y los widgets leen de él. Mientras no has elegido, es el ámbar de
    // la casa (el instrumento por defecto es la guitarra, que ya es ámbar).
    return AnimatedTheme(
      data: AppTheme.themeFor(
        skin: AppTheme.skinOf(_settings.instrument),
        brightness: Theme.of(context).brightness,
      ),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Acordes')),
        body: AppBackground(child: content),
      ),
    );
  }

  Widget _buildFlow(BuildContext context) {
    return Column(
      children: [
        _StepBar(current: _step, onTap: (i) => _goTo(i, forward: i > _step)),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final dx = _forward ? 0.07 : -0.07;
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(dx, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: KeyedSubtree(
              key: ValueKey(_step),
              child: _stepContent(context),
            ),
          ),
        ),
        _Footer(
          step: _step,
          count: _matchCount,
          onBack: _step == 0 ? null : _back,
          onNext: _next,
          onStart: _matchCount > 0 ? _start : null,
        ),
      ],
    );
  }

  Widget _stepContent(BuildContext context) {
    switch (_Step.values[_step]) {
      case _Step.instrumento:
        return _instrumentStep(context);
      case _Step.modo:
        return _modeStep(context);
      case _Step.acordes:
        return _chordsStep(context);
    }
  }

  // ---------------------------------------------------------------------------
  // Paso 1: instrumento
  // ---------------------------------------------------------------------------

  Widget _instrumentStep(BuildContext context) {
    return _StepLayout(
      title: '¿Con qué vas a tocar?',
      subtitle: 'Los diagramas y las posiciones se adaptan al instrumento.',
      maxWidth: 880,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cards = [
            for (final instrument in PracticeInstrument.values)
              _InstrumentCard(
                instrument: instrument,
                selected: _settings.instrument == instrument,
                available: _countFor(
                  _settings.categories,
                  guitar: instrument.isGuitar,
                ),
                onTap: () => _pick(() {
                  _settings = _settings.copyWith(instrument: instrument);
                  _countCache = null;
                }),
              ),
          ];
          if (constraints.maxWidth < 560) {
            return Column(
              children: [
                for (final card in cards) ...[
                  card,
                  if (card != cards.last) const SizedBox(height: 16),
                ],
              ],
            );
          }
          // IntrinsicHeight iguala la altura de las tarjetas; sin él, el
          // stretch dentro de un scroll vertical pediría altura infinita.
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final card in cards) ...[
                  Expanded(child: card),
                  if (card != cards.last) const SizedBox(width: 18),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Paso 2: modo
  // ---------------------------------------------------------------------------

  Widget _modeStep(BuildContext context) {
    return _StepLayout(
      title: 'Elige tu modo',
      subtitle: 'Cada uno practica una cosa distinta. Puedes cambiarlo cuando quieras.',
      maxWidth: 1180,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cards = [
            for (final mode in PracticeMode.values)
              _ModeCard(
                mode: mode,
                selected: _settings.mode == mode,
                detail: _modeDetail(mode),
                onTap: () => _pick(
                  () => _settings = _settings.copyWith(mode: mode),
                ),
              ),
          ];
          if (constraints.maxWidth < 840) {
            return Column(
              children: [
                for (final card in cards) ...[
                  card,
                  if (card != cards.last) const SizedBox(height: 16),
                ],
              ],
            );
          }
          // IntrinsicHeight iguala la altura de las tarjetas; sin él, el
          // stretch dentro de un scroll vertical pediría altura infinita.
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final card in cards) ...[
                  Expanded(child: card),
                  if (card != cards.last) const SizedBox(width: 18),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  String _modeDetail(PracticeMode mode) {
    switch (mode) {
      case PracticeMode.descubrimiento:
        return 'Sin reloj · avanzas tú';
      case PracticeMode.contrarreloj:
        return '${_settings.secondsPerChord} s por acorde';
      case PracticeMode.hastaAcertar:
        return 'No pasa hasta que lo des por tocado';
    }
  }

  // ---------------------------------------------------------------------------
  // Paso 3: qué acordes
  // ---------------------------------------------------------------------------

  Widget _chordsStep(BuildContext context) {
    final counts = _categoryCounts;
    return _StepLayout(
      title: '¿Con qué acordes?',
      subtitle: 'Marca las familias que quieras practicar.',
      maxWidth: 980,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 860
                  ? 3
                  : constraints.maxWidth >= 520
                      ? 2
                      : 1;
              const gap = 14.0;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final category in ChordCategory.values)
                    SizedBox(
                      width: width,
                      child: _CategoryCard(
                        category: category,
                        count: counts[category] ?? 0,
                        selected: _settings.categories.contains(category),
                        onTap: () => _toggleCategory(category),
                      ),
                    ),
                ],
              );
            },
          ),
          if (_isGuitar) ...[
            const SizedBox(height: 18),
            _OptionTile(
              icon: Icons.horizontal_rule_rounded,
              title: 'Solo acordes con cejilla',
              subtitle: 'Para practicar la ceja a propósito.',
              value: _settings.onlyBarre,
              onChanged: (v) => setState(() {
                _settings = _settings.copyWith(onlyBarre: v);
                _countCache = null;
              }),
            ),
          ],
          if (_settings.mode == PracticeMode.contrarreloj) ...[
            const SizedBox(height: 14),
            _SecondsCard(
              seconds: _settings.secondsPerChord,
              onChanged: (v) => setState(
                () => _settings = _settings.copyWith(secondsPerChord: v),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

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
  });

  final String title;
  final String subtitle;
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 6),
              Text(subtitle, style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  )),
              const SizedBox(height: 24),
              child,
            ],
          ),
        ),
      ),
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
                        ? 'Elige al menos una categoría con acordes.'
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
class _Check extends StatelessWidget {
  const _Check({required this.selected, this.size = 28, this.color});
  final bool selected;
  final double size;

  /// Color del tilde. Sin él, el primario del tema; con él, el del instrumento.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tick = color ?? scheme.primary;
    // Sobre un color claro se escribe oscuro y al contrario, calculado y no
    // elegido a ojo, que las pieles de instrumento varían mucho de luminosidad.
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

/// Tarjeta grande de instrumento, con el número de acordes disponibles.
class _InstrumentCard extends StatelessWidget {
  const _InstrumentCard({
    required this.instrument,
    required this.selected,
    required this.available,
    required this.onTap,
  });

  final PracticeInstrument instrument;
  final bool selected;
  final int available;
  final VoidCallback onTap;

  static const Map<PracticeInstrument, IconData> _icons = {
    PracticeInstrument.guitarra: Icons.music_note_rounded,
    PracticeInstrument.piano: Icons.piano_rounded,
  };

  static const Map<PracticeInstrument, String> _detail = {
    PracticeInstrument.guitarra: 'Diagramas de mástil con digitación y cejillas',
    PracticeInstrument.piano: 'Las teclas que pisas, con el dedo de cada una',
  };

  /// El color propio del instrumento: tiñe la tarjeta entera, no solo el icono.
  InstrumentSkin get _skin => AppTheme.skinOf(instrument);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Pressable(
      onTap: onTap,
      depth: 6,
      borderRadius: 22,
      color: selected ? _skin.tint(scheme, 0.14) : scheme.surfaceContainerLow,
      edgeColor: selected ? _skin.edge(0.42) : null,
      border: Border.all(
        color: selected ? _skin.base : scheme.outlineVariant,
        width: selected ? 2.5 : 1,
      ),
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
      child: Column(
        children: [
          Align(
            alignment: Alignment.topRight,
            child: _Check(selected: selected, size: 24, color: _skin.base),
          ),
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _skin.gradient,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: _skin.base.withValues(alpha: 0.38),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(_icons[instrument], size: 38, color: _skin.onBase),
          ),
          const SizedBox(height: 16),
          Text(instrument.label, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(
            _detail[instrument]!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: selected
                  ? _skin.base.withValues(alpha: 0.18)
                  : scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$available acordes',
              style: theme.textTheme.labelMedium?.copyWith(
                color: selected ? _skin.base : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de modo de práctica, con ilustración propia arriba: la carta que
/// eliges como quien elige modo de juego.
class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.mode,
    required this.selected,
    required this.detail,
    required this.onTap,
  });

  final PracticeMode mode;
  final bool selected;
  final String detail;
  final VoidCallback onTap;

  static const Map<PracticeMode, List<Color>> _gradients = {
    PracticeMode.descubrimiento: AppTheme.coolGradient,
    PracticeMode.contrarreloj: [Color(0xFFFFC94D), Color(0xFFF5A524)],
    PracticeMode.hastaAcertar: [Color(0xFFE8743C), Color(0xFFC2410C)],
  };

  static const Map<PracticeMode, IconData> _detailIcons = {
    PracticeMode.descubrimiento: Icons.explore_rounded,
    PracticeMode.contrarreloj: Icons.timer_rounded,
    PracticeMode.hastaAcertar: Icons.verified_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final gradient = _gradients[mode]!;

    return Pressable(
      onTap: onTap,
      depth: 6,
      borderRadius: 22,
      padding: EdgeInsets.zero,
      color: selected
          ? Color.lerp(scheme.surface, scheme.primary, 0.08)!
          : scheme.surfaceContainerLow,
      edgeColor: selected ? Pressable.darken(scheme.primary, 0.38) : null,
      border: Border.all(
        color: selected ? scheme.primary : scheme.outlineVariant,
        width: selected ? 2.5 : 1,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 132,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ModeArtPainter(mode: mode, colors: gradient),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.elasticOut,
                      scale: selected ? 1 : 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'ELEGIDO',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: gradient.last,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mode.label, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    mode.description,
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Icon(_detailIcons[mode], size: 15, color: gradient.last),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          detail,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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

/// Tarjeta de familia de acordes, con cuántos acordes aporta.
class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final ChordCategory category;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final empty = count == 0;

    return Pressable(
      onTap: empty ? null : onTap,
      depth: 5,
      borderRadius: 18,
      color: selected
          ? Color.lerp(scheme.surface, scheme.primary, 0.12)!
          : scheme.surfaceContainerLow,
      edgeColor: selected ? Pressable.darken(scheme.primary, 0.36) : null,
      border: Border.all(
        color: selected ? scheme.primary : scheme.outlineVariant,
        width: selected ? 2.5 : 1,
      ),
      padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
      child: Opacity(
        opacity: empty ? 0.45 : 1,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(category.label, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 3),
                  Text(
                    empty ? 'Sin acordes aquí' : '$count acordes',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: selected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _Check(selected: selected, size: 24),
          ],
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
          Slider(
            min: 3,
            max: 20,
            divisions: 17,
            value: seconds.toDouble(),
            label: '$seconds s',
            onChanged: (v) => onChanged(v.round()),
          ),
        ],
      ),
    );
  }
}
