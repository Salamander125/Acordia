import 'package:flutter/material.dart';

import '../models/practice.dart';
import '../services/chord_service.dart';
import '../services/intento_repository.dart';
import '../services/sesion_practica.dart';
import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/chord_view.dart';
import '../widgets/practice_fx.dart';
import '../widgets/pressable.dart';

/// Pantalla donde ocurre la práctica, según el modo elegido:
///  - Descubrimiento: navegas libre por los acordes del filtro.
///  - Contrarreloj: cuenta atrás por acorde y pasa solo al agotarse.
///  - Hasta acertar: te quedas en el acorde hasta confirmar ("Lo tengo").
///  - A ciegas: solo el nombre, sin diagrama.
///
/// La pantalla es **tonta a propósito** (Árbol 5): toda la lógica — de dónde
/// sale cada reto, quién lo confirma, cómo se juzga — vive en
/// [SesionDePractica]. Aquí solo se escucha y se pinta; el día que llegue un
/// modo nuevo, esta clase apenas crece.
class ChordPracticeScreen extends StatefulWidget {
  const ChordPracticeScreen({
    super.key,
    required this.service,
    required this.settings,
  });

  final ChordService service;
  final PracticeSettings settings;

  @override
  State<ChordPracticeScreen> createState() => _ChordPracticeScreenState();
}

class _ChordPracticeScreenState extends State<ChordPracticeScreen> {
  late final SesionDePractica _sesion;

  PracticeSettings get _s => widget.settings;

  @override
  void initState() {
    super.initState();
    _sesion = SesionDePractica(
      service: widget.service,
      settings: _s,
      registrar: IntentoRepository().registrar,
    )..empezar();
  }

  @override
  void dispose() {
    _sesion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Toda la pantalla de práctica se tiñe del color del instrumento: el Theme
    // cambia el `primary` y la paleta del fondo, y como fondo, barra, botones y
    // acentos leen del tema, se re-tiñen solos sin que ningún widget sepa de qué
    // instrumento se trata. Al salir de la ruta, vuelve el tema de la casa.
    //
    // El fondo envuelve al Scaffold en vez de ir dentro del body. Metido en el
    // body solo pinta por debajo de la barra superior, y como el Scaffold es
    // transparente, la franja de la barra enseñaba lo que hubiera detrás: en el
    // armazón, su fondo; abierta como ruta propia, negro con el título encima
    // sin contraste. Envolviendo, el degradado es continuo de arriba abajo.
    return AnimatedTheme(
      data: AppTheme.themeFor(
        skin: AppTheme.skinOf(_s.instrument),
        brightness: Theme.of(context).brightness,
      ),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      child: AppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text(_s.mode.label)),
          // La vista entera escucha la sesión y se repinta cuando algo cambia
          // en ella; no hay un solo `setState` propio en esta pantalla.
          body: ListenableBuilder(
            listenable: _sesion,
            builder: (context, _) => _sesion.vacia
                ? const Center(child: Text('No hay acordes en tu selección.'))
                : Stack(
                    children: [
                      SafeArea(top: false, child: _buildMode(context)),
                      Positioned.fill(
                        child: PracticeFxLayer(id: _sesion.fxId, event: _sesion.fx),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildMode(BuildContext context) {
    switch (_s.mode) {
      case PracticeMode.descubrimiento:
        return _buildDiscovery(context);
      case PracticeMode.contrarreloj:
        return _buildTimed(context);
      case PracticeMode.hastaAcertar:
        return _buildUntilRight(context);
      case PracticeMode.aCiegas:
        return _buildBlind(context);
    }
  }

  /// Marcador de arriba: reloj (si toca), racha y acordes hechos. Un único
  /// widget para los tres modos de juego: nada que duplicar al añadir uno.
  Widget _hud(BuildContext context, {bool withClock = false}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Reloj + racha + contador no caben en un móvil con el texto largo.
        // En estrecho el contador se queda en el número: el "hechos" se
        // entiende por el icono del tilde que lleva al lado.
        final tight = constraints.maxWidth < 400;
        return Padding(
          padding: EdgeInsets.fromLTRB(tight ? 14 : 20, 12, tight ? 14 : 20, 0),
          // Separa con spaceBetween en vez de con un Spacer. Un Spacer es un
          // Expanded, así que cualquier Flexible hermano se repartiría con él
          // el hueco libre a medias y la pastilla se quedaría en nada. Sin
          // Spacer, el grupo de la derecha puede encoger cuando hace falta.
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (withClock)
                _Countdown(
                  remaining: _sesion.restante,
                  total: _s.secondsPerChord,
                  skin: AppTheme.skinOf(_s.instrument),
                )
              else
                const SizedBox.shrink(),
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StreakPill(streak: _sesion.racha),
                    SizedBox(width: tight ? 6 : 10),
                    Flexible(
                      child: _counterPill(
                        context,
                        tight ? '${_sesion.hechos}' : '${_sesion.hechos} hechos',
                        icon: Icons.check_rounded,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _counterPill(BuildContext context, String text, {IconData? icon}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: scheme.onSurfaceVariant),
            const SizedBox(width: 6),
          ],
          // El ellipsis de arriba no servía de nada: dentro de un Row con
          // mainAxisSize.min el texto siempre pedía su ancho natural.
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chordCard(BuildContext context, CartaJuego carta,
      {bool allowPositionNav = false, bool oculto = false}) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ReactionBox(
            id: _sesion.fxId,
            good: _sesion.fx?.good ?? true,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 330),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.92, end: 1.0).animate(anim),
                      child: child,
                    ),
                  ),
                  child: oculto
                      ? _nombreACiegas(context, carta)
                      : KeyedSubtree(
                          key: ValueKey(
                              '${carta.nombre}-${carta.etiqueta ?? ''}-${_s.instrument}'),
                          child: ChordView(
                            resolved: carta.resolved,
                            instrument: _s.instrument,
                            etiqueta: carta.etiqueta,
                            position: _sesion.posicion,
                            onPosition: allowPositionNav
                                ? _sesion.navegarPosicion
                                : null,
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

  /// Lo único que enseña el modo a ciegas: el nombre, nada de diagrama.
  Widget _nombreACiegas(BuildContext context, CartaJuego carta) {
    final theme = Theme.of(context);
    return Padding(
      key: ValueKey('${carta.nombre}-${carta.etiqueta ?? ''}-ciego'),
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Text(
        carta.resolved.fullLabel,
        textAlign: TextAlign.center,
        style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }

  /// Botón grande de acción, con el relieve de la casa.
  Widget _actionButton(
    BuildContext context, {
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final skin = AppTheme.skinOf(_s.instrument);
    return Pressable(
      onTap: onTap,
      depth: 6,
      borderRadius: 16,
      color: skin.base,
      edgeColor: skin.edge(0.32),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: skin.onBase),
          const SizedBox(width: 8),
          Text(
            label,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 17,
              color: skin.onBase,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscovery(BuildContext context) {
    final carta = _sesion.repertorio[_sesion.indice];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            children: [
              const Spacer(),
              _counterPill(
                context,
                'Acorde ${_sesion.indice + 1} de ${_sesion.repertorio.length}',
                icon: Icons.explore_rounded,
              ),
            ],
          ),
        ),
        QuipBubble(id: _sesion.quipId, quip: _sesion.quip),
        Expanded(child: _chordCard(context, carta, allowPositionNav: true)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed:
                    _sesion.indice > 0 ? () => _sesion.navegarIndice(-1) : null,
                icon: const Icon(Icons.chevron_left),
                label: const Text('Anterior'),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _sesion.indice < _sesion.repertorio.length - 1
                    ? () => _sesion.navegarIndice(1)
                    : null,
                icon: const Icon(Icons.chevron_right),
                label: const Text('Siguiente'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Pista bajo el acorde: si el micro escucha, lo dice; si no, recuerda que
  /// el botón confirma a mano.
  Widget _audioHint(BuildContext context) {
    final theme = Theme.of(context);
    if (!_sesion.escuchando) {
      return Text(
        'Pulsa «Lo tengo» cuando lo tengas.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.hearing_rounded, size: 16, color: AppTheme.teal),
            const SizedBox(width: 6),
            Text(
              'Escuchando… toca el acorde',
              style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.teal),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _MedidorParecido(valor: _sesion.parecido, ganando: _sesion.ganando),
      ],
    );
  }

  Widget _buildTimed(BuildContext context) {
    final carta = _sesion.actual!;
    return Column(
      children: [
        _hud(context, withClock: true),
        QuipBubble(id: _sesion.quipId, quip: _sesion.quip),
        Expanded(child: _chordCard(context, carta)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            children: [
              _audioHint(context),
              const SizedBox(height: 8),
              _actionButton(
                context,
                label: 'Lo tengo',
                icon: Icons.check_rounded,
                onTap: _sesion.confirmar,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUntilRight(BuildContext context) {
    final carta = _sesion.actual!;
    return Column(
      children: [
        _hud(context),
        QuipBubble(id: _sesion.quipId, quip: _sesion.quip),
        Expanded(child: _chordCard(context, carta)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            children: [
              _actionButton(
                context,
                label: 'Lo tengo',
                icon: Icons.check_rounded,
                onTap: _sesion.confirmar,
              ),
              const SizedBox(height: 8),
              _audioHint(context),
            ],
          ),
        ),
      ],
    );
  }

  /// El modo a ciegas: igual que "hasta que suene" pero sin diagrama. Es la
  /// prueba de que el Árbol 5 cumple lo prometido — añadir un modo cuesta
  /// esto, nada más: ni un campo nuevo en la sesión, ni tocar los otros tres.
  Widget _buildBlind(BuildContext context) {
    final carta = _sesion.actual!;
    return Column(
      children: [
        _hud(context),
        QuipBubble(id: _sesion.quipId, quip: _sesion.quip),
        Expanded(child: _chordCard(context, carta, oculto: true)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            children: [
              _actionButton(
                context,
                label: 'Lo tengo',
                icon: Icons.check_rounded,
                onTap: _sesion.confirmar,
              ),
              const SizedBox(height: 8),
              _audioHint(context),
            ],
          ),
        ),
      ],
    );
  }
}

/// Medidor en vivo del parecido con el acorde objetivo: una barra que se llena
/// y se pone verde al pasar el umbral. Sirve de "te oigo, vas cerca" para quien
/// toca y para calibrar el umbral con oído real.
class _MedidorParecido extends StatelessWidget {
  const _MedidorParecido({
    required this.valor,
    this.ganando = false,
    this.umbral = 0.80,
    this.umbralInmediato = 0.90,
  });

  final double valor;

  /// Si el acorde pedido gana a todos los rivales. Si no, la barra no se pone
  /// verde aunque esté alta: lo que suena se parece más a otro acorde.
  final bool ganando;

  final double umbral;
  final double umbralInmediato;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = valor.clamp(0.0, 1.0);
    final cerca = v >= umbral && ganando;
    final color = cerca
        ? AppTheme.teal
        : Color.lerp(scheme.outlineVariant, AppTheme.copper, v)!;
    return SizedBox(
      width: 220,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 10,
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: v,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                // Marca del umbral: a partir de aquí cuenta como acierto.
                Align(
                  alignment: Alignment(2 * umbral - 1, 0),
                  child: Container(width: 2, height: 10, color: scheme.onSurface),
                ),
                // Y la del nivel claro, donde se acepta al instante.
                Align(
                  alignment: Alignment(2 * umbralInmediato - 1, 0),
                  child: Container(
                    width: 2,
                    height: 10,
                    color: scheme.onSurface.withValues(alpha: 0.35),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Cuenta atrás del modo contrarreloj: un anillo que se vacía, cambia de color
/// (el del instrumento → cobre → rojo) y, en los últimos segundos, salta en cada
/// tictac para meter prisa.
class _Countdown extends StatelessWidget {
  const _Countdown({
    required this.remaining,
    required this.total,
    required this.skin,
  });

  final int remaining;
  final int total;

  /// El color del instrumento con el que se está practicando.
  final InstrumentSkin skin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ratio = total == 0 ? 0.0 : (remaining / total).clamp(0.0, 1.0);
    final urgent = remaining <= 3;
    // Empieza en el color del instrumento y migra a rojo conforme aprieta.
    final color = ratio > 0.4
        ? skin.base
        : Color.lerp(AppTheme.copper, scheme.error,
            ((0.4 - ratio) / 0.4).clamp(0.0, 1.0))!;

    final dial = SizedBox(
      width: 52,
      height: 52,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: ratio),
        duration: const Duration(milliseconds: 520),
        builder: (context, value, _) => Stack(
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: value,
              strokeWidth: 5,
              backgroundColor: scheme.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation(color),
            ),
            Text(
              '$remaining',
              style: theme.textTheme.titleMedium?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );

    return Row(
      children: [
        // En los últimos segundos el reloj pega un salto en cada tictac.
        TweenAnimationBuilder<double>(
          key: ValueKey(urgent ? remaining : -1),
          tween: Tween(begin: urgent ? 1.22 : 1.0, end: 1),
          duration: const Duration(milliseconds: 420),
          curve: Curves.elasticOut,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: dial,
        ),
        const SizedBox(width: 10),
        Text('segundos', style: theme.textTheme.bodySmall),
      ],
    );
  }
}
