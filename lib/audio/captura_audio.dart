/// Captura del micrófono en crudo, ya convertida a muestras float [-1, 1].
///
/// Reutilizable por el afinador y el entrenador de acordes. Pide la fuente
/// **sin procesar** (clave en Android: si no, el control automático de ganancia
/// y la supresión de ruido destrozan la señal musical) y entrega cada trozo en
/// float. No filtra ni ventanea: eso lo hace cada consumidor a su gusto, porque
/// el afinador quiere la banda de una cuerda y los acordes una mucho más ancha.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

class CapturaAudio {
  CapturaAudio({this.sampleRate = 16000});

  final int sampleRate;
  final AudioRecorder _rec = AudioRecorder();
  StreamSubscription<Uint8List>? _sub;

  /// Pide permiso de micrófono (lo solicita al usuario si hace falta).
  Future<bool> tienePermiso() => _rec.hasPermission();

  /// Empieza a capturar. Llama a [onMuestras] con cada trozo ya en float.
  Future<void> iniciar(
    void Function(Float64List muestras) onMuestras, {
    void Function(Object error)? onError,
  }) async {
    final stream = await _rec.startStream(
      RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: sampleRate,
        numChannels: 1,
        androidConfig: const AndroidRecordConfig(
          audioSource: AndroidAudioSource.unprocessed,
        ),
        autoGain: false,
        echoCancel: false,
        noiseSuppress: false,
      ),
    );
    _sub = stream.listen(
      (bytes) => onMuestras(_pcm16AFloat(bytes)),
      onError: onError,
    );
  }

  /// Para la captura; se puede volver a [iniciar].
  Future<void> parar() async {
    await _sub?.cancel();
    _sub = null;
    await _rec.stop();
  }

  /// Libera el micrófono. No reutilizar tras llamarla.
  void dispose() {
    _sub?.cancel();
    _rec.dispose();
  }

  static Float64List _pcm16AFloat(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    final n = bytes.length ~/ 2;
    final out = Float64List(n);
    for (var i = 0; i < n; i++) {
      out[i] = data.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return out;
  }
}
