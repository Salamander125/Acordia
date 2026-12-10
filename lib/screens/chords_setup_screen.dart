import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/chord.dart';
import '../models/practice.dart';
import '../services/chord_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/pressable.dart';
import '../widgets/selectable_card.dart';
import 'chord_practice_screen.dart';

part 'chords_setup_widgets.dart';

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
    // Los cuatro principales se ven siempre, sin scroll. Guitarra y piano se
    // pueden elegir ya; bajo y batería salen con su color pero marcados
    // "Pronto", a la espera del Árbol 14. El orden agrupa por familia: cuerdas
    // arriba (guitarra, bajo), teclas y percusión abajo (piano, batería).
    _InstrumentCard real(
      PracticeInstrument inst,
      IconData icon,
      String detail, {
      required bool compact,
    }) =>
        _InstrumentCard(
          label: inst.label,
          icon: icon,
          detail: detail,
          skin: AppTheme.skinOf(inst),
          selected: _settings.instrument == inst,
          available: _countFor(_settings.categories, guitar: inst.isGuitar),
          compact: compact,
          onTap: () => _pick(() {
            _settings = _settings.copyWith(instrument: inst);
            _countCache = null;
          }),
        );

    _InstrumentCard soon(
      String label,
      IconData icon,
      String detail,
      InstrumentSkin skin, {
      required bool compact,
    }) =>
        _InstrumentCard(
          label: label,
          icon: icon,
          detail: detail,
          skin: skin,
          selected: false,
          comingSoon: true,
          compact: compact,
        );

    List<_InstrumentCard> buildCards({required bool compact}) => [
          real(PracticeInstrument.guitarra, Icons.music_note_rounded,
              'Diagramas de mástil con digitación y cejillas', compact: compact),
          soon('Bajo', Icons.graphic_eq_rounded,
              'Las cuatro cuerdas graves', AppTheme.bassSkin, compact: compact),
          real(PracticeInstrument.piano, Icons.piano_rounded,
              'Las teclas que pisas, con el dedo de cada una', compact: compact),
          soon('Batería', Icons.album_rounded, 'Golpes y ritmo',
              AppTheme.drumsSkin, compact: compact),
        ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // En escritorio caben los cuatro en fila; el paso hace scroll normal.
        if (constraints.maxWidth >= 720) {
          final cards = buildCards(compact: false);
          return _StepLayout(
            title: '¿Con qué vas a tocar?',
            subtitle: 'Los diagramas y las posiciones se adaptan al instrumento.',
            maxWidth: 1040,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    Expanded(child: cards[i]),
                    if (i < cards.length - 1) const SizedBox(width: 16),
                  ],
                ],
              ),
            ),
          );
        }

        // En móvil: los cuatro en una rejilla de 2×2, sin scroll.
        return _StepLayout(
          title: '¿Con qué vas a tocar?',
          subtitle: 'Toca el tuyo. Los diagramas se adaptan al instrumento.',
          scrollable: false,
          child: _PagedCardGrid(cards: buildCards(compact: true)),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Paso 2: modo
  // ---------------------------------------------------------------------------

  Widget _modeStep(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;

        // Tocar un modo ya no lo elige a ciegas: despliega su ficha con la
        // descripción, y desde ahí se decide si quedárselo.
        _ModeCard card(PracticeMode mode, {required bool compact}) => _ModeCard(
              mode: mode,
              selected: _settings.mode == mode,
              detail: _modeDetail(mode),
              compact: compact,
              onTap: () => _openModeSheet(mode),
            );

        // En escritorio caben todas en fila; el paso hace scroll como el resto.
        if (wide) {
          return _StepLayout(
            title: 'Elige tu modo',
            subtitle:
                'Cada uno practica una cosa distinta. Puedes cambiarlo cuando quieras.',
            maxWidth: 1180,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final mode in PracticeMode.values) ...[
                    Expanded(child: card(mode, compact: false)),
                    if (mode != PracticeMode.values.last)
                      const SizedBox(width: 18),
                  ],
                ],
              ),
            ),
          );
        }

        // En móvil: dos columnas y, cuando no quepan, se pasa de página en vez
        // de hacer scroll. Más cómodo cuando los modos se multipliquen.
        return _StepLayout(
          title: 'Elige tu modo',
          subtitle: 'Desliza para ver más. Puedes cambiarlo cuando quieras.',
          scrollable: false,
          child: _PagedCardGrid(
            cards: [
              for (final mode in PracticeMode.values) card(mode, compact: true),
            ],
          ),
        );
      },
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

  /// Despliega la ficha de un modo: su descripción y el botón para quedárselo.
  /// Se tiñe del instrumento activo, como el resto del asistente. Al elegir,
  /// cierra la ficha y hace lo mismo que antes hacía el toque directo: fija el
  /// modo y pasa al siguiente paso.
  void _openModeSheet(PracticeMode mode) {
    final brightness = Theme.of(context).brightness;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Theme(
        data: AppTheme.themeFor(
          skin: AppTheme.skinOf(_settings.instrument),
          brightness: brightness,
        ),
        child: Builder(
          builder: (themedContext) => Container(
            decoration: BoxDecoration(
              color: Theme.of(themedContext).colorScheme.surfaceContainerLow,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: _ModePreviewSheet(
              mode: mode,
              detail: _modeDetail(mode),
              onChoose: () {
                Navigator.of(sheetContext).pop();
                _pick(() => _settings = _settings.copyWith(mode: mode));
              },
            ),
          ),
        ),
      ),
    );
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
