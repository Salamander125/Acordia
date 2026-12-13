import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../audio/detector_acordes.dart';
import '../models/chord.dart';
import '../models/practice.dart';
import '../models/quips.dart';
import '../services/chord_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/chord_view.dart';
import '../widgets/practice_fx.dart';
import '../widgets/pressable.dart';

/// Pantalla donde ocurre la práctica, según el modo elegido:
///  - Descubrimiento: navegas libre por los acordes del filtro.
///  - Contrarreloj: cuenta atrás por acorde y pasa solo al agotarse.
///  - Hasta acertar: te quedas en el acorde hasta confirmar ("Lo tengo").
///    Cuando llegue la detección de audio sustituirá a ese botón.
///
/// Además de mostrar el acorde, la pantalla **reacciona**: lleva la cuenta de
/// la racha, mide lo que tardas en cada acorde y responde con partículas,
/// destellos y comentarios sacados del [QuipBook] según lo que acabe de pasar.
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
  final Random _rng = Random();
  final QuipBook _quips = QuipBook();

  /// Mide lo que se tarda en cada acorde, para saber si vas rápido o lento.
  final Stopwatch _clock = Stopwatch();

  late final List<CartaJuego> _pool;
  int _index = 0;
  CartaJuego? _current;
  int _position = 0;

  int _done = 0;
  int _streak = 0;
  int _best = 0;

  Timer? _timer;
  int _remaining = 0;

  /// Detección por micro: confirma el acorde por oído en los modos de juego.
  /// Queda a `null` si no hay permiso de micrófono; entonces vale el botón.
  DetectorAcordes? _detector;
  bool _escuchando = false;

  /// Último parecido (0..1) con el acorde objetivo, para el medidor en vivo.
  double _parecido = 0;

  /// Si el acorde pedido es ahora mismo el que mejor encaja, o si suena más a
  /// otro del repertorio (entonces el medidor no se pone verde).
  bool _ganando = false;

  /// Contadores que disparan los efectos: al cambiar, la capa correspondiente
  /// reinicia su animación.
  int _fxId = 0;
  int _quipId = 0;
  FxEvent? _fx;
  Quip? _quip;

  /// El acorde anterior acabó mal (se agotó el tiempo o costó mucho).
  bool _lastWasBad = false;

  /// Últimos acordes salidos (por nombre), para detectar repeticiones.
  final List<String> _recent = [];

  PracticeSettings get _s => widget.settings;

  bool get _isPlayMode => _s.mode != PracticeMode.descubrimiento;

  @override
  void initState() {
    super.initState();
    _pool = widget.service.cartasJuego(
      nivelMax: _s.nivelMax,
      guitar: _s.instrument.isGuitar,
      onlyBarre: _s.onlyBarre && _s.instrument.isGuitar,
    )..shuffle(_rng);

    if (_pool.isEmpty) return;

    if (_isPlayMode) {
      _current = _pool[_rng.nextInt(_pool.length)];
      _remember(_current!);
      if (_s.mode == PracticeMode.contrarreloj) _startTimer();
    }
    _clock.start();
    _quip = _quips.pick(QuipSituation.arranque);
    _quipId++;

    if (_isPlayMode) _iniciarAudio();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _detector?.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Detección de acordes por micro (modos de juego)
  // ---------------------------------------------------------------------------

  /// Arranca la escucha si hay permiso de micrófono. Si no lo hay, no pasa
  /// nada: se sigue confirmando a mano con el botón.
  Future<void> _iniciarAudio() async {
    final det = DetectorAcordes()
      ..onAcierto = _onAciertoAudio
      ..onLectura = _onLectura;
    final ok = await det.tienePermiso();
    if (!ok || !mounted) {
      det.dispose();
      return;
    }
    _detector = det;
    await det.iniciar(
      _current?.plantilla ?? const [],
      rivales: _rivalesDe(_current),
      onError: (_) {},
    );
    if (mounted) setState(() => _escuchando = true);
  }

  /// Las plantillas de los demás acordes en juego, para que el detector solo dé
  /// por bueno el pedido si puntúa más que todos ellos. Se excluyen las formas
  /// con el mismo nombre: son el mismo acorde, no un rival.
  List<List<double>> _rivalesDe(CartaJuego? carta) {
    if (carta == null) return const [];
    return [
      for (final c in _pool)
        if (c.nombre != carta.nombre) c.plantilla,
    ];
  }

  /// Cada lectura del micro: actualiza el medidor de parecido en vivo (sirve de
  /// señal de "te oigo, vas cerca" y para calibrar el umbral).
  void _onLectura(LecturaAcorde lectura) {
    if (!mounted) return;
    final p = lectura.resultado.parecido;
    final gana = p > lectura.resultado.mejorRival;
    if ((p - _parecido).abs() > 0.01 || gana != _ganando) {
      setState(() {
        _parecido = p;
        _ganando = gana;
      });
    }
  }

  /// La detección da el acorde por tocado: mismo camino que pulsar "Lo tengo".
  void _onAciertoAudio() {
    if (mounted && _isPlayMode) _confirm();
  }

  // ---------------------------------------------------------------------------
  // Reloj del modo contrarreloj
  // ---------------------------------------------------------------------------

  void _startTimer() {
    _timer?.cancel();
    _remaining = _s.secondsPerChord;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _remaining--;
        if (_remaining <= 0) {
          final emitted = _score(timedOut: true);
          _nextChord(arrivalQuip: !emitted);
          _remaining = _s.secondsPerChord;
        }
      });
    });
  }

  // ---------------------------------------------------------------------------
  // Puntuación y reacciones
  // ---------------------------------------------------------------------------

  /// Anota lo que acaba de pasar y lanza los efectos. Devuelve `true` si ha
  /// soltado un comentario (para que el acorde siguiente no pise otro).
  bool _score({required bool timedOut}) {
    final seconds = _clock.elapsedMilliseconds / 1000.0;
    _done++;

    QuipSituation situation;
    double intensity;

    if (timedOut) {
      final rompeRacha = _streak >= 3;
      _streak = 0;
      intensity = 0.4;
      situation = rompeRacha ? QuipSituation.rachaRota : QuipSituation.agotado;
    } else {
      _streak++;
      if (_streak > _best) _best = _streak;
      intensity = seconds < 1.5
          ? 1.0
          : seconds < 3
              ? 0.78
              : seconds < 8
                  ? 0.52
                  : 0.32;
      situation = _successSituation(seconds);
    }

    // El golpe en la mano va con la intensidad de lo que ha pasado: un acierto
    // rápido se celebra fuerte, uno lento apenas se nota, y agotar el tiempo
    // da un golpe seco. En el móvil esto se siente antes de que la vista
    // llegue a leer el comentario.
    if (timedOut) {
      HapticFeedback.heavyImpact();
    } else if (intensity >= 0.78) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }

    _fx = FxEvent(good: !timedOut, intensity: intensity);
    _fxId++;
    _lastWasBad = timedOut || seconds >= 8;

    // "bien" es tan corriente que solo se dice de vez en cuando.
    if (situation == QuipSituation.bien && _rng.nextDouble() > 0.35) {
      return false;
    }

    _quip = _quips.pick(
      situation,
      n: situation == QuipSituation.racha
          ? _streak
          : situation == QuipSituation.hito
              ? _done
              : null,
    );
    _quipId++;
    return true;
  }

  /// Qué merece comentarse cuando el acorde sale bien, por orden de interés.
  QuipSituation _successSituation(double seconds) {
    if (_isStreakMilestone(_streak)) return QuipSituation.racha;
    if (_isDoneMilestone(_done)) return QuipSituation.hito;
    if (_done == 60 || _done == 120) return QuipSituation.maraton;
    if (_lastWasBad && seconds < 3) return QuipSituation.remontada;
    if (seconds < 1.5) return QuipSituation.relampago;
    if (seconds < 3) return QuipSituation.rapido;
    if (seconds >= 8) return QuipSituation.lento;
    return QuipSituation.bien;
  }

  static bool _isStreakMilestone(int s) =>
      s == 3 || s == 5 || s == 10 || s == 15 || s == 20 || (s >= 30 && s % 10 == 0);

  static bool _isDoneMilestone(int d) =>
      d == 10 || d == 25 || d == 50 || d == 100 || (d >= 150 && d % 50 == 0);

  /// Comentario sobre el acorde que acaba de aparecer (lleva cejilla, es raro,
  /// ya había salido...). Solo a veces, para que no canse.
  void _maybeArrivalQuip(CartaJuego carta) {
    if (_rng.nextDouble() > 0.45) return;

    final situations = <QuipSituation>[];
    if (_recent.where((c) => c == carta.nombre).length > 1) {
      situations.add(QuipSituation.repetido);
    }
    if (carta.complejidad == ComplejidadCalidad.avanzada) {
      situations.add(QuipSituation.raro);
    }
    if (_s.instrument.isGuitar) {
      if (carta.tieneCejilla) situations.add(QuipSituation.cejilla);
      if (carta.esAbierto) situations.add(QuipSituation.abierto);
    }
    if (situations.isEmpty) return;

    _quip = _quips.pick(
      situations[_rng.nextInt(situations.length)],
      chord: carta.nombre,
    );
    _quipId++;
  }

  // ---------------------------------------------------------------------------
  // Avanzar
  // ---------------------------------------------------------------------------

  void _remember(CartaJuego carta) {
    _recent.add(carta.nombre);
    while (_recent.length > 5) {
      _recent.removeAt(0);
    }
  }

  CartaJuego _pickRandomDifferent() {
    if (_pool.length < 2) return _current ?? _pool.first;
    var next = _current!;
    while (next == _current) {
      next = _pool[_rng.nextInt(_pool.length)];
    }
    return next;
  }

  void _nextChord({bool arrivalQuip = true}) {
    _current = _pickRandomDifferent();
    _remember(_current!);
    _position = 0;
    _clock
      ..reset()
      ..start();
    if (arrivalQuip) _maybeArrivalQuip(_current!);
    _parecido = 0;
    _detector?.objetivoNuevo(
      _current!.plantilla,
      rivales: _rivalesDe(_current),
    );
  }

  /// El usuario da el acorde por tocado.
  void _confirm() {
    setState(() {
      final emitted = _score(timedOut: false);
      _nextChord(arrivalQuip: !emitted);
      if (_s.mode == PracticeMode.contrarreloj) {
        _remaining = _s.secondsPerChord;
        _startTimer();
      }
    });
  }

  void _navigate(int delta) {
    setState(() {
      _index = (_index + delta).clamp(0, _pool.length - 1);
      _position = 0;
      _clock
        ..reset()
        ..start();
      final carta = _pool[_index];
      _remember(carta);
      _maybeArrivalQuip(carta);
    });
  }

  // ---------------------------------------------------------------------------
  // Interfaz
  // ---------------------------------------------------------------------------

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
        body: _pool.isEmpty
            ? const Center(child: Text('No hay acordes en tu selección.'))
            : Stack(
                children: [
                  SafeArea(top: false, child: _buildMode(context)),
                  Positioned.fill(
                    child: PracticeFxLayer(id: _fxId, event: _fx),
                  ),
                ],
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
    }
  }

  /// Marcador de arriba: reloj (si toca), racha y acordes hechos.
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
                  remaining: _remaining,
                  total: _s.secondsPerChord,
                  skin: AppTheme.skinOf(_s.instrument),
                )
              else
                const SizedBox.shrink(),
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StreakPill(streak: _streak),
                    SizedBox(width: tight ? 6 : 10),
                    Flexible(
                      child: _counterPill(
                        context,
                        tight ? '$_done' : '$_done hechos',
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
      {bool allowPositionNav = false}) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ReactionBox(
            id: _fxId,
            good: _fx?.good ?? true,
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
                  child: KeyedSubtree(
                    key: ValueKey(
                        '${carta.nombre}-${carta.etiqueta ?? ''}-${_s.instrument}'),
                    child: ChordView(
                      resolved: carta.resolved,
                      instrument: _s.instrument,
                      etiqueta: carta.etiqueta,
                      position: _position,
                      onPosition: allowPositionNav
                          ? (i) => setState(() => _position = i)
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
    final carta = _pool[_index];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            children: [
              const Spacer(),
              _counterPill(
                context,
                'Acorde ${_index + 1} de ${_pool.length}',
                icon: Icons.explore_rounded,
              ),
            ],
          ),
        ),
        QuipBubble(id: _quipId, quip: _quip),
        Expanded(child: _chordCard(context, carta, allowPositionNav: true)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: _index > 0 ? () => _navigate(-1) : null,
                icon: const Icon(Icons.chevron_left),
                label: const Text('Anterior'),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed:
                    _index < _pool.length - 1 ? () => _navigate(1) : null,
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
    if (!_escuchando) {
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
        _MedidorParecido(valor: _parecido, ganando: _ganando),
      ],
    );
  }

  Widget _buildTimed(BuildContext context) {
    final carta = _current!;
    return Column(
      children: [
        _hud(context, withClock: true),
        QuipBubble(id: _quipId, quip: _quip),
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
                onTap: _confirm,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUntilRight(BuildContext context) {
    final carta = _current!;
    return Column(
      children: [
        _hud(context),
        QuipBubble(id: _quipId, quip: _quip),
        Expanded(child: _chordCard(context, carta)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            children: [
              _actionButton(
                context,
                label: 'Lo tengo',
                icon: Icons.check_rounded,
                onTap: _confirm,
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
