import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

/// Reproductor pensado para practicar: permite subir/bajar el tono en
/// semitonos y cambiar la velocidad de forma independiente.
///
/// El cambio de tono real (`setPitch`) está soportado en Android. En otras
/// plataformas puede no tener efecto, por eso se muestra un aviso.
class AudioPracticePlayer extends StatefulWidget {
  const AudioPracticePlayer({super.key, required this.audioPath});

  final String audioPath;

  @override
  State<AudioPracticePlayer> createState() => _AudioPracticePlayerState();
}

class _AudioPracticePlayerState extends State<AudioPracticePlayer> {
  final AudioPlayer _player = AudioPlayer();

  int _semitones = 0; // -12 .. +12
  double _speed = 1.0; // 0.5 .. 1.5
  bool _loop = false;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(covariant AudioPracticePlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audioPath != widget.audioPath) {
      _init();
    }
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _player.setLoopMode(_loop ? LoopMode.one : LoopMode.off);
      await _player.setFilePath(widget.audioPath);
      await _applyPitch();
      await _player.setSpeed(_speed);
    } catch (e) {
      _error = 'No se pudo cargar el audio: $e';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // El factor de tono es 2^(semitonos/12).
  double get _pitchFactor => math.pow(2, _semitones / 12).toDouble();

  Future<void> _applyPitch() async {
    try {
      await _player.setPitch(_pitchFactor);
    } catch (e) {
      // En plataformas sin soporte de pitch, lo ignoramos sin romper.
      _error = 'El cambio de tono no está soportado en esta plataforma.';
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get _pitchLabel {
    if (_semitones == 0) return 'Tono original';
    final sign = _semitones > 0 ? '+' : '';
    return '$sign$_semitones semitono${_semitones.abs() == 1 ? '' : 's'}';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),

        // Barra de progreso + tiempos.
        StreamBuilder<Duration>(
          stream: _player.positionStream,
          builder: (context, snapshot) {
            final position = snapshot.data ?? Duration.zero;
            final total = _player.duration ?? Duration.zero;
            final max = total.inMilliseconds.toDouble();
            final value = position.inMilliseconds
                .clamp(0, max.toInt())
                .toDouble();
            return Column(
              children: [
                Slider(
                  value: max > 0 ? value : 0,
                  max: max > 0 ? max : 1,
                  onChanged: max > 0
                      ? (v) =>
                          _player.seek(Duration(milliseconds: v.round()))
                      : null,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmt(position)),
                      Text(_fmt(total)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),

        // Controles de reproducción.
        StreamBuilder<PlayerState>(
          stream: _player.playerStateStream,
          builder: (context, snapshot) {
            final state = snapshot.data;
            final playing = state?.playing ?? false;
            final processing = state?.processingState;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  iconSize: 36,
                  tooltip: 'Atrás 5s',
                  onPressed: () => _player.seek(
                    _player.position - const Duration(seconds: 5),
                  ),
                  icon: const Icon(Icons.replay_5),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  iconSize: 44,
                  onPressed: () {
                    if (processing == ProcessingState.completed) {
                      _player.seek(Duration.zero);
                      _player.play();
                    } else if (playing) {
                      _player.pause();
                    } else {
                      _player.play();
                    }
                  },
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                ),
                const SizedBox(width: 8),
                IconButton(
                  iconSize: 36,
                  tooltip: 'Adelante 5s',
                  onPressed: () => _player.seek(
                    _player.position + const Duration(seconds: 5),
                  ),
                  icon: const Icon(Icons.forward_5),
                ),
                const SizedBox(width: 8),
                IconButton(
                  iconSize: 30,
                  tooltip: 'Repetir',
                  isSelected: _loop,
                  onPressed: () async {
                    setState(() => _loop = !_loop);
                    await _player
                        .setLoopMode(_loop ? LoopMode.one : LoopMode.off);
                  },
                  icon: Icon(_loop ? Icons.repeat_one : Icons.repeat),
                ),
              ],
            );
          },
        ),

        const Divider(height: 24),

        // Control de TONO.
        Row(
          children: [
            const Icon(Icons.music_note),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Tono:  $_pitchLabel',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            if (_semitones != 0)
              TextButton(
                onPressed: () async {
                  setState(() => _semitones = 0);
                  await _applyPitch();
                  setState(() {});
                },
                child: const Text('Reset'),
              ),
          ],
        ),
        Slider(
          value: _semitones.toDouble(),
          min: -12,
          max: 12,
          divisions: 24,
          label: _pitchLabel,
          onChanged: (v) => setState(() => _semitones = v.round()),
          onChangeEnd: (_) async {
            await _applyPitch();
            setState(() {});
          },
        ),

        const SizedBox(height: 8),

        // Control de VELOCIDAD.
        Row(
          children: [
            const Icon(Icons.speed),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Velocidad:  ${_speed.toStringAsFixed(2)}x',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            if (_speed != 1.0)
              TextButton(
                onPressed: () async {
                  setState(() => _speed = 1.0);
                  await _player.setSpeed(_speed);
                },
                child: const Text('Reset'),
              ),
          ],
        ),
        Slider(
          value: _speed,
          min: 0.5,
          max: 1.5,
          divisions: 20,
          label: '${_speed.toStringAsFixed(2)}x',
          onChanged: (v) => setState(() => _speed = v),
          onChangeEnd: (v) => _player.setSpeed(v),
        ),
      ],
    );
  }
}
