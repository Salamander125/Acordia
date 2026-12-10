import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pitch_detector_dart/pitch_detector.dart';
import 'package:record/record.dart';

import '../theme/app_theme.dart';
import '../widgets/app_background.dart';

/// Afinador — la primera prueba de fuego del audio.
///
/// No es una pantalla "bonita" todavía: es la prueba de que **la función base
/// funciona** en un móvil de verdad. Captura el micro en crudo, detecta el tono
/// de una sola nota y te dice cuál es y si está afinada.
///
/// Decisiones que se están probando aquí:
///  - **Audio sin procesar** (`AndroidAudioSource.unprocessed`): Android por
///    defecto le mete cancelación de ruido y de eco al micro, que destroza la
///    detección de tono. Aquí se pide en crudo, y además se apagan a mano el
///    autoganancia, el eco y el ruido.
///  - **Una nota, no acordes**: detectar varias notas a la vez (un acorde) es
///    mucho más difícil. Primero probamos que una nota suelta sale fiable; de
///    ahí en adelante ya se construye.
///
/// La detección (YIN) corre de momento en el isolate principal. Si se nota que
/// tironea, el siguiente paso es moverla a un isolate aparte, como dice el plan.
class TunerScreen extends StatefulWidget {
  const TunerScreen({super.key});

  @override
  State<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends State<TunerScreen> {
  // 44.1 kHz y una ventana de 2048 muestras: el tamaño que YIN espera. A ese
  // ritmo, una ventana son ~46 ms de sonido.
  static const int _sampleRate = 44100;
  static const int _bufferSize = 2048;
  static const int _windowBytes = _bufferSize * 2; // PCM16 = 2 bytes/muestra

  final AudioRecorder _recorder = AudioRecorder();
  final PitchDetector _detector =
      PitchDetector(audioSampleRate: _sampleRate * 1.0, bufferSize: _bufferSize);

  StreamSubscription<Uint8List>? _sub;
  final List<int> _bytes = [];
  bool _processing = false;

  /// Estados posibles de la pantalla.
  _Estado _estado = _Estado.parado;
  String? _error;

  // Última lectura.
  double? _hz;
  _Nota? _nota;

  @override
  void dispose() {
    _sub?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _empezar() async {
    setState(() {
      _error = null;
      _estado = _Estado.pidiendoPermiso;
    });

    try {
      final permitido = await _recorder.hasPermission();
      if (!mounted) return;
      if (!permitido) {
        setState(() => _estado = _Estado.sinPermiso);
        return;
      }

      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: _sampleRate,
          numChannels: 1,
          // El sonido sin tocar: ningún "arreglo" del sistema que falsee el tono.
          androidConfig: AndroidRecordConfig(
            audioSource: AndroidAudioSource.unprocessed,
          ),
          autoGain: false,
          echoCancel: false,
          noiseSuppress: false,
        ),
      );
      if (!mounted) return;

      _bytes.clear();
      _sub = stream.listen(_onChunk, onError: (Object e) {
        if (mounted) {
          setState(() {
            _error = '$e';
            _estado = _Estado.parado;
          });
        }
      });
      setState(() => _estado = _Estado.escuchando);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _estado = _Estado.parado;
        });
      }
    }
  }

  Future<void> _parar() async {
    await _sub?.cancel();
    _sub = null;
    await _recorder.stop();
    if (!mounted) return;
    setState(() {
      _estado = _Estado.parado;
      _hz = null;
      _nota = null;
    });
  }

  void _onChunk(Uint8List chunk) {
    _bytes.addAll(chunk);
    // No dejar crecer el buffer: solo interesa el sonido más reciente.
    if (_bytes.length > _windowBytes * 2) {
      _bytes.removeRange(0, _bytes.length - _windowBytes * 2);
    }
    if (_bytes.length >= _windowBytes && !_processing) {
      _procesarVentana();
    }
  }

  Future<void> _procesarVentana() async {
    _processing = true;
    try {
      final ventana = Uint8List.fromList(
        _bytes.sublist(_bytes.length - _windowBytes),
      );
      final r = await _detector.getPitchFromIntBuffer(ventana);
      if (!mounted) return;
      // Solo nos fiamos de lecturas con tono claro y en un rango sensato.
      if (r.pitched && r.pitch >= 40 && r.pitch <= 1500) {
        setState(() {
          _hz = r.pitch;
          _nota = _Nota.desdeHz(r.pitch);
        });
      }
    } catch (_) {
      // Una ventana mala no es grave: llega otra en 46 ms.
    } finally {
      _processing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // El afinador es una herramienta: se tiñe del verde agua reservado para eso.
    return Theme(
      data: AppTheme.themeFor(
        skin: AppTheme.toolSkin,
        brightness: Theme.of(context).brightness,
      ),
      child: AppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: const Text('Afinador')),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _cuerpo(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cuerpo(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    switch (_estado) {
      case _Estado.parado:
      case _Estado.pidiendoPermiso:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.graphic_eq_rounded, size: 64, color: scheme.primary),
            const SizedBox(height: 20),
            Text('Afinador', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'Toca una cuerda y te digo qué nota es y si está afinada.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _estado == _Estado.pidiendoPermiso ? null : _empezar,
              icon: const Icon(Icons.mic_rounded),
              label: const Text('Empezar a escuchar'),
            ),
          ],
        );

      case _Estado.sinPermiso:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.mic_off_rounded, size: 64, color: scheme.error),
            const SizedBox(height: 20),
            Text('Sin micrófono no hay afinador',
                style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              'Hace falta permiso para usar el micrófono. Puedes dárselo en los '
              'ajustes del teléfono y volver a intentarlo.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 28),
            OutlinedButton(
              onPressed: () => setState(() => _estado = _Estado.parado),
              child: const Text('Volver'),
            ),
          ],
        );

      case _Estado.escuchando:
        return _escuchando(context);
    }
  }

  Widget _escuchando(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final nota = _nota;
    final cents = nota?.cents ?? 0;
    final afinado = nota != null && cents.abs() <= 5;
    final color = nota == null
        ? scheme.onSurfaceVariant
        : (afinado ? AppTheme.teal : scheme.primary);

    return Column(
      children: [
        const Spacer(),
        Text(
          nota?.nombre ?? '—',
          style: theme.textTheme.displayLarge?.copyWith(
            color: color,
            fontSize: 120,
            height: 1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _hz == null ? 'Escuchando…' : '${_hz!.toStringAsFixed(1)} Hz',
          style: theme.textTheme.titleMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 40),
        _Aguja(cents: nota == null ? null : cents, afinado: afinado),
        const SizedBox(height: 16),
        if (nota != null)
          Text(
            afinado
                ? '¡Afinado!'
                : (cents < 0 ? 'Un poco baja ♭' : 'Un poco alta ♯'),
            style: theme.textTheme.titleMedium?.copyWith(color: color),
          ),
        const Spacer(),
        OutlinedButton.icon(
          onPressed: _parar,
          icon: const Icon(Icons.stop_rounded),
          label: const Text('Parar'),
        ),
      ],
    );
  }
}

enum _Estado { parado, pidiendoPermiso, sinPermiso, escuchando }

/// Una aguja de afinador: una regla de −50 a +50 cents con un marcador que se
/// mueve y se pone verde al centrar.
class _Aguja extends StatelessWidget {
  const _Aguja({required this.cents, required this.afinado});

  /// Desviación en cents (−50..+50). Nulo = no hay nota.
  final double? cents;
  final bool afinado;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = (cents ?? 0).clamp(-50.0, 50.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final pos = w / 2 + (c / 50) * (w / 2 - 14);
        return SizedBox(
          height: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // La regla.
              Container(
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              // La marca del centro (afinado).
              Container(
                width: 2,
                height: 28,
                color: scheme.outline,
              ),
              // El marcador móvil.
              if (cents != null)
                Positioned(
                  left: pos - 12,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 90),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: afinado ? AppTheme.teal : scheme.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: (afinado ? AppTheme.teal : scheme.primary)
                              .withValues(alpha: 0.5),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Una nota musical deducida de una frecuencia: su nombre y cuántos cents se
/// desvía de la afinación exacta.
class _Nota {
  const _Nota(this.nombre, this.cents);

  final String nombre;
  final double cents;

  static const List<String> _nombres = [
    'C', 'C♯', 'D', 'D♯', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'A♯', 'B',
  ];

  /// La nota más cercana a [hz], con la desviación en cents.
  ///
  /// La referencia es La = 440 Hz (nota MIDI 69). La fórmula estándar:
  /// semitonos desde el La = 12·log2(hz/440).
  factory _Nota.desdeHz(double hz) {
    final midiExacto = 69 + 12 * (math.log(hz / 440) / math.ln2);
    final midi = midiExacto.round();
    final cents = (midiExacto - midi) * 100;
    final nombre = _nombres[midi % 12];
    final octava = (midi ~/ 12) - 1;
    return _Nota('$nombre$octava', cents);
  }
}
