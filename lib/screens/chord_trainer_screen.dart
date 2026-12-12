import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../audio/detector_acordes.dart';
import '../audio/validador_acorde.dart';
import '../models/chord.dart';
import '../theme/app_theme.dart';
import '../widgets/app_background.dart';

/// Entrenador de acordes (primer envite del Árbol 10).
///
/// Te pide un acorde, escuchas por el micro y valida por **cromagrama**: no
/// adivina el acorde, comprueba que suena EL que ha pedido (sus notas las da el
/// modelo). Muestra las 12 casillas de energía para poder calibrar los umbrales
/// con guitarra real, igual que el medidor que usamos en el afinador.
class ChordTrainerScreen extends StatefulWidget {
  const ChordTrainerScreen({super.key});

  @override
  State<ChordTrainerScreen> createState() => _ChordTrainerScreenState();
}

enum _Estado { parado, pidiendoPermiso, sinPermiso, escuchando }

const int _sampleRate = 16000;
const int _tamano = 4096; // ~256 ms de análisis

/// Acordes del primer envite: abiertos básicos, donde la detección es fiable.
final List<Chord> _acordes = [
  Chord.named('C', 'major'),
  Chord.named('G', 'major'),
  Chord.named('D', 'major'),
  Chord.named('A', 'major'),
  Chord.named('E', 'major'),
  Chord.named('A', 'minor'),
  Chord.named('E', 'minor'),
  Chord.named('D', 'minor'),
];

class _ChordTrainerScreenState extends State<ChordTrainerScreen> {
  late final DetectorAcordes _detector;

  _Estado _estado = _Estado.parado;
  String? _error;

  int _indice = 0;
  List<double>? _chroma;
  ResultadoAcorde? _resultado;
  bool _acertado = false;

  Chord get _acorde => _acordes[_indice];

  @override
  void initState() {
    super.initState();
    _detector = DetectorAcordes(sampleRate: _sampleRate, tamano: _tamano)
      ..onLectura = _onLectura
      ..onAcierto = _onAcierto;
  }

  @override
  void dispose() {
    _detector.dispose();
    super.dispose();
  }

  Future<void> _empezar() async {
    setState(() {
      _estado = _Estado.pidiendoPermiso;
      _error = null;
    });
    try {
      final ok = await _detector.tienePermiso();
      if (!mounted) return;
      if (!ok) {
        setState(() => _estado = _Estado.sinPermiso);
        return;
      }
      _reiniciarEstado();
      await _detector.iniciar(
        _acorde.notePitchClasses,
        onError: (e) {
          if (mounted) {
            setState(() {
              _estado = _Estado.parado;
              _error = '$e';
            });
          }
        },
      );
      if (!mounted) return;
      setState(() => _estado = _Estado.escuchando);
    } catch (e) {
      if (mounted) {
        setState(() {
          _estado = _Estado.parado;
          _error = '$e';
        });
      }
    }
  }

  Future<void> _parar() async {
    await _detector.parar();
    if (!mounted) return;
    setState(() => _estado = _Estado.parado);
  }

  void _onLectura(LecturaAcorde l) {
    if (!mounted) return;
    setState(() {
      _chroma = l.chroma;
      _resultado = l.resultado;
    });
  }

  void _onAcierto() {
    if (!mounted) return;
    setState(() => _acertado = true);
    HapticFeedback.mediumImpact();
    _programarSiguiente();
  }

  void _programarSiguiente() {
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted && _acertado && _estado == _Estado.escuchando) {
        _siguiente();
      }
    });
  }

  void _siguiente() {
    setState(() {
      _indice = (_indice + 1) % _acordes.length;
      _reiniciarEstado();
    });
    _detector.objetivoNuevo(_acorde.notePitchClasses);
  }

  void _reiniciarEstado() {
    _acertado = false;
    _chroma = null;
    _resultado = null;
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.themeFor(
        skin: AppTheme.toolSkin,
        brightness: Theme.of(context).brightness,
      ),
      child: AppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: const Text('Entrenador de acordes')),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: switch (_estado) {
                _Estado.escuchando => _buildEscuchando(context),
                _Estado.pidiendoPermiso => const Center(
                    child: CircularProgressIndicator(),
                  ),
                _ => _buildInicio(context),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInicio(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.piano_rounded, size: 64, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            _estado == _Estado.sinPermiso
                ? 'Necesito permiso para usar el micrófono.'
                : 'Te pido un acorde y escucho si lo tocas bien.',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _empezar,
            icon: const Icon(Icons.mic_rounded),
            label: const Text('Empezar'),
          ),
        ],
      ),
    );
  }

  Widget _buildEscuchando(BuildContext context) {
    final theme = Theme.of(context);
    final r = _resultado;
    final notas = _acorde.notePitchClasses.toSet();

    return Column(
      children: [
        Text(_acorde.fullLabel, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          _acorde.noteNames.join(' · '),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        _Diana(nombre: _acorde.name, acertado: _acertado),
        const SizedBox(height: 16),
        Text(
          _acertado
              ? '¡Bien!'
              : (r == null ? 'Toca el acorde' : 'Sigue sonando…'),
          style: theme.textTheme.titleMedium?.copyWith(
            color: _acertado ? AppTheme.teal : theme.colorScheme.primary,
          ),
        ),
        const Spacer(),
        if (_chroma != null) _BarrasChroma(chroma: _chroma!, objetivo: notas),
        const SizedBox(height: 8),
        Text(
          r == null
              ? '—'
              : 'en foco ${(r.enFoco * 100).round()}%  ·  '
                  'nota floja ${(r.peorNota * 100).round()}%',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _siguiente,
                icon: const Icon(Icons.skip_next_rounded),
                label: const Text('Siguiente'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: _parar,
                icon: const Icon(Icons.stop_rounded),
                label: const Text('Parar'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// El círculo central con el nombre del acorde; se tiñe de verde al acertar.
class _Diana extends StatelessWidget {
  const _Diana({required this.nombre, required this.acertado});

  final String nombre;
  final bool acertado;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = acertado ? AppTheme.teal : theme.colorScheme.primary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 172,
      height: 172,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: acertado ? 0.18 : 0.08),
        border: Border.all(color: color, width: 3),
        boxShadow: acertado
            ? [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 28)]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            nombre,
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          if (acertado)
            const Icon(Icons.check_rounded, color: AppTheme.teal, size: 32),
        ],
      ),
    );
  }
}

/// Las 12 casillas de energía del cromagrama; en teal las notas del acorde.
class _BarrasChroma extends StatelessWidget {
  const _BarrasChroma({required this.chroma, required this.objetivo});

  final List<double> chroma;
  final Set<int> objetivo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxV = chroma.reduce((a, b) => a > b ? a : b);
    final escala = maxV <= 0 ? 1.0 : maxV;
    return Column(
      children: [
        SizedBox(
          height: 64,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var pc = 0; pc < 12; pc++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: FractionallySizedBox(
                      heightFactor: (chroma[pc] / escala).clamp(0.02, 1.0),
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        decoration: BoxDecoration(
                          color: objetivo.contains(pc)
                              ? AppTheme.teal
                              : theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.35),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var pc = 0; pc < 12; pc++)
              Expanded(
                child: Text(
                  kCanonicalNoteNames[pc],
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 9,
                    color: objetivo.contains(pc)
                        ? AppTheme.teal
                        : theme.colorScheme.onSurfaceVariant,
                    fontWeight:
                        objetivo.contains(pc) ? FontWeight.w700 : null,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
