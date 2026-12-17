import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

import '../audio/deteccion_tono.dart';
import '../audio/filtros.dart';
import '../models/afinacion.dart';
import '../services/afinacion_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/clavijero_afinacion.dart';
import '../widgets/pua_afinacion.dart';

/// Afinador dirigido: eliges una afinación (o te creas la tuya) y, al tocar una
/// cuerda, detecta sola a qué cuerda te acercas y te dice si estás por encima o
/// por debajo de la nota que le toca. Solo da "afinado" cuando aciertas esa
/// nota, como los afinadores de las apps de pago, pero con todas las
/// afinaciones gratis.
///
/// El audio se capta en crudo (`unprocessed`) para que Android no "limpie" el
/// micro y falsee el tono, y a 16 kHz, que a la guitarra le sobra y ayuda a
/// pillar las cuerdas graves.
class TunerScreen extends StatefulWidget {
  const TunerScreen({super.key});

  @override
  State<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends State<TunerScreen> {
  // 16 kHz en vez de 44.1: la guitarra vive entre 82 y 330 Hz, no hace falta
  // más. Y a menos frecuencia se atenúan los armónicos agudos que despistaban
  // al detector en las cuerdas graves, así que la 6ª (mi, ~82 Hz) entra antes.
  static const int _sampleRate = 16000;
  // 3072 muestras a 16 kHz son ~192 ms: unos 15 ciclos del mi grave. Ventana
  // larga para que las cuerdas graves, que llevan poca energía (sobre todo una
  // eléctrica sin enchufar), se detecten bien.
  static const int _bufferSize = 3072;

  // Por debajo de este volumen (RMS, de 0 a 1) es ruido de fondo y no se
  // detecta nada. Muy bajo a propósito, para pillar cuerdas apenas rozadas
  // (incluso una eléctrica sin enchufar): el RMS se mide sobre la señal ya
  // filtrada, donde el ruido queda aún más bajo que los ~0.0004 medidos, y la
  // mediana descarta lo que no sea una nota sostenida. Si volviera a colarse
  // ruido, subirlo un pelín.
  static const double _umbralRuido = 0.0012;

  // Claridad mínima (0..1) de la detección para fiarnos. Descarta ruido y
  // sonidos poco periódicos aunque suenen fuerte (golpes, voces).
  static const double _claridadMin = 0.6;

  // Hay que mantener la nota a tono este tiempo para darla por buena, y así el
  // visto no se enciende por una coincidencia de paso.
  static const Duration _tiempoAfinada = Duration(milliseconds: 500);

  // Lecturas seguidas claramente en otra cuerda antes de cambiar de objetivo,
  // para que un salto suelto no cambie la nota que se muestra.
  static const int _switchHold = 4;

  // Margen para dar por buena la afinación.
  static const double _centsAfinado = 5;

  final AudioRecorder _recorder = AudioRecorder();
  final DetectorTono _detector = DetectorTono(sampleRate: _sampleRate * 1.0);
  final FiltroGuitarra _filtro = FiltroGuitarra(_sampleRate * 1.0);
  // El "ding" al afinar. handleAudioSessionActivation: false es CLAVE: si se
  // deja en true, just_audio activa la sesión de audio de Android al reproducir
  // y eso corta la grabación del micro (la cuerda afinada dejaba de captar).
  final AudioPlayer _sfx = AudioPlayer(handleAudioSessionActivation: false);

  // Afinaciones guardadas: acceso rápido y las creadas por la persona.
  final AfinacionRepository _repoAfinaciones = AfinacionRepository();

  // Para estabilizar: quedarse con la mediana de las últimas lecturas, que hace
  // falta ver al menos unas cuantas para fiarse. Así una lectura suelta mala
  // (el típico salto de un tono) no mueve la nota mostrada.
  static const int _ventanaHistorial = 5;
  static const int _minHistorial = 3;

  StreamSubscription<Uint8List>? _sub;
  final List<double> _muestras = []; // audio ya filtrado, en coma flotante
  final List<double> _historial = []; // últimas notas detectadas (MIDI)
  bool _processing = false;

  _Estado _estado = _Estado.parado;
  String? _error;

  // Afinación elegida y transposición en semitonos sobre ella.
  Afinacion _base = afinacionesGuitarra.first;
  int _offset = 0;
  Afinacion get _afinacion =>
      _offset == 0 ? _base : _base.transportar(_offset, nombre: _base.nombre);
  String get _etiquetaAfinacion => _offset == 0
      ? _afinacion.nombre
      : '${_base.nombre} · ${etiquetaOffset(_offset)}';

  // Lo que se muestra: la cuerda objetivo (se queda fija aunque la detección
  // salte), la desviación en cents, y si está dada por afinada.
  int? _objetivo; // 0 = 6ª (la más grave)
  double _cents = 0;
  double? _hz;
  int _framesFuera = 0; // lecturas seguidas lejos del objetivo actual
  DateTime? _afinadaDesde; // desde cuándo está a tono
  bool _afinada = false;
  DateTime? _silencioHasta; // ventana en que ignoramos el micro (suena el ding)

  bool _auto = true; // autodetección de cuerda
  final Set<int> _afinadas = {}; // cuerdas ya dadas por afinadas (0 = 6ª)

  @override
  void initState() {
    super.initState();
    // Precargar el "ding" de confirmación (sonido propio, ver assets/sounds).
    _sfx.setAsset('assets/sounds/afinada.wav');
    // Cargar las afinaciones guardadas (acceso rápido y las mías).
    _repoAfinaciones.load().then((_) {
      if (mounted) setState(() {});
    });
    // El afinador es para afinar: en cuanto entras, se pone a escuchar. No hay
    // nada que "activar".
    _empezar();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _recorder.dispose();
    _sfx.dispose();
    super.dispose();
  }

  void _elegirCuerda(int i) {
    setState(() {
      _objetivo = i;
      _afinada = _afinadas.contains(i);
      _afinadaDesde = null;
      _framesFuera = 0;
      _historial.clear();
    });
  }

  void _setAuto(bool v) {
    setState(() {
      _auto = v;
      _framesFuera = 0;
      _afinadaDesde = null;
      _historial.clear();
    });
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
          androidConfig: AndroidRecordConfig(
            audioSource: AndroidAudioSource.unprocessed,
          ),
          autoGain: false,
          echoCancel: false,
          noiseSuppress: false,
        ),
      );
      if (!mounted) return;

      _muestras.clear();
      _historial.clear();
      _filtro.reiniciar();
      _objetivo = null;
      _afinada = false;
      _afinadaDesde = null;
      _framesFuera = 0;
      _afinadas.clear();
      _silencioHasta = null;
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
      _objetivo = null;
      _afinada = false;
      _afinadaDesde = null;
    });
  }

  void _onChunk(Uint8List chunk) {
    // Convertir PCM16 a coma flotante y pasarlo por el filtro de banda de
    // guitarra, muestra a muestra, guardando solo el audio ya limpio.
    final data = ByteData.sublistView(chunk);
    final n = chunk.length ~/ 2;
    for (var i = 0; i < n; i++) {
      final s = data.getInt16(i * 2, Endian.little) / 32768.0;
      _muestras.add(_filtro.procesar(s));
    }
    if (_muestras.length > _bufferSize * 2) {
      _muestras.removeRange(0, _muestras.length - _bufferSize * 2);
    }
    if (_muestras.length >= _bufferSize && !_processing) {
      _procesarVentana();
    }
  }

  Future<void> _procesarVentana() async {
    _processing = true;
    try {
      // Mientras suena nuestro "ding", no escuchamos: el micro se oiría a sí
      // mismo (el ding pasa el filtro), saltaría la lectura y se volvería a
      // disparar en bucle hasta que la cuerda deja de sonar.
      if (_silencioHasta != null && DateTime.now().isBefore(_silencioHasta!)) {
        return;
      }
      final ventana = _muestras.sublist(_muestras.length - _bufferSize);
      // Solo intentamos detectar si hay sonido suficiente; por debajo del
      // umbral es ruido de fondo.
      if (_rms(ventana) >= _umbralRuido) {
        final t = _detector.detectar(ventana);
        if (t != null && t.claridad >= _claridadMin) {
          _historial.add(midiDeHz(t.hz));
          if (_historial.length > _ventanaHistorial) _historial.removeAt(0);
        } else {
          _historial.clear();
        }
      } else {
        _historial.clear();
      }
      if (!mounted) return;

      // La nota de verdad es la mediana de las últimas lecturas: ignora los
      // saltos sueltos del detector.
      final double? midi =
          _historial.length >= _minHistorial ? _mediana(_historial) : null;

      // Sin lectura buena: mantenemos lo que hay (nota, aguja y visto) para que
      // no haya microcortes. Lo que ves no parpadea entre pulsaciones.
      if (midi == null) return;

      final afinacion = _afinacion;
      final cercana = afinacion.cuerdaMasCercana(hzDeMidiD(midi)).cuerda;
      final ahora = DateTime.now();
      var confirmar = false;

      setState(() {
        // En automático fijamos la cuerda más cercana; en manual la elige el
        // usuario tocando un círculo de arriba.
        if (_auto) _objetivo ??= cercana;
        final objetivo = _objetivo;
        if (objetivo == null) return; // manual sin cuerda elegida todavía

        var cents = (midi - afinacion.cuerdas[objetivo]) * 100;

        // Solo en automático cambiamos de objetivo, y solo si te vas claramente
        // a otra cuerda y se mantiene (un salto suelto no cambia la nota).
        if (_auto && cents.abs() > 150) {
          _framesFuera++;
          if (_framesFuera >= _switchHold) {
            _objetivo = cercana;
            _framesFuera = 0;
            cents = (midi - afinacion.cuerdas[_objetivo!]) * 100;
            _afinada = _afinadas.contains(_objetivo);
            _afinadaDesde = null;
          }
        } else {
          _framesFuera = 0;
        }
        _cents = cents;
        _hz = hzDeMidiD(midi);

        final actual = _objetivo!;
        // Confirmación: hay que aguantar a tono un mínimo de tiempo, y el visto
        // se queda (con histéresis) hasta que te desafinas de verdad.
        if (cents.abs() <= _centsAfinado) {
          _afinadaDesde ??= ahora;
          if (!_afinada && ahora.difference(_afinadaDesde!) >= _tiempoAfinada) {
            _afinada = true;
            _afinadas.add(actual);
            confirmar = true;
          }
        } else {
          _afinadaDesde = null;
          if (cents.abs() > 15) _afinada = false;
          if (cents.abs() > 25) _afinadas.remove(actual); // se desafinó
        }
      });

      if (confirmar) {
        HapticFeedback.mediumImpact();
        // Sordina mientras suena el ding (~420 ms) más un margen de decaimiento.
        _silencioHasta =
            DateTime.now().add(const Duration(milliseconds: 650));
        unawaited(_ding());
      }
    } catch (_) {
      // Una ventana mala no es grave: llega otra enseguida.
    } finally {
      _processing = false;
    }
  }

  /// Reproduce el "ding" sin bloquear el bucle de detección.
  Future<void> _ding() async {
    try {
      await _sfx.seek(Duration.zero);
      await _sfx.play();
    } catch (_) {}
  }

  /// La mediana de una lista (no la modifica).
  double _mediana(List<double> xs) {
    final s = List<double>.of(xs)..sort();
    final n = s.length;
    return n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2;
  }

  /// Volumen de la ventana (RMS, de 0 a 1) del audio ya filtrado.
  double _rms(List<double> muestras) {
    if (muestras.isEmpty) return 0;
    double suma = 0;
    for (final s in muestras) {
      suma += s * s;
    }
    return math.sqrt(suma / muestras.length);
  }

  Future<void> _abrirAfinaciones() async {
    final brillo = Theme.of(context).brightness;
    final sel = await showModalBottomSheet<_SeleccionAfinacion>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Theme(
        data: AppTheme.themeFor(skin: AppTheme.toolSkin, brightness: brillo),
        child: Builder(
          builder: (themed) => Container(
            decoration: BoxDecoration(
              color: Theme.of(themed).colorScheme.surfaceContainerLow,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: _AfinacionSheet(
              repo: _repoAfinaciones,
              base: _base,
              offset: _offset,
            ),
          ),
        ),
      ),
    );
    if (sel != null && mounted) {
      setState(() {
        _base = sel.base;
        _offset = sel.offset;
        // La afinación cambió: las cuerdas afinadas ya no valen.
        _afinadas.clear();
        _afinada = false;
        _afinadaDesde = null;
        _objetivo = null;
        _historial.clear();
      });
    }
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
          appBar: AppBar(
            titleSpacing: 12,
            title: _TituloAfinacion(
              etiqueta: _etiquetaAfinacion,
              onTap: _abrirAfinaciones,
            ),
          ),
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
              'Elige una afinación, toca una cuerda y te digo si está a tono.',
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
    final afinacion = _afinacion;
    final objetivo = _objetivo;
    final afinado = _afinada;
    final color = objetivo == null
        ? scheme.onSurfaceVariant
        : (afinado ? AppTheme.teal : scheme.primary);
    final nombre =
        objetivo == null ? '—' : nombreDeMidi(afinacion.cuerdas[objetivo]);

    return Column(
      children: [
        const SizedBox(height: 8),
        // Las cuerdas de la afinación: resaltada la activa, con visto las ya
        // afinadas, y en manual se tocan para elegir cuál afinar.
        _FilaCuerdas(
          afinacion: afinacion,
          activa: objetivo,
          afinadas: _afinadas,
          onElegir: _auto ? null : _elegirCuerda,
        ),
        const SizedBox(height: 14),
        _ToggleAuto(auto: _auto, onChanged: _setAuto),
        const Spacer(),
        _NotaCircular(
          nota: nombre,
          color: color,
          afinado: afinado,
          activo: objetivo != null,
        ),
        const SizedBox(height: 14),
        Text(
          objetivo == null
              ? (_auto ? 'Toca una cuerda' : 'Elige una cuerda arriba')
              : (afinado
                  ? '¡Afinada!'
                  : (_cents < 0 ? 'Tensa un poco' : 'Afloja un poco')),
          style: theme.textTheme.titleMedium?.copyWith(color: color),
        ),
        const SizedBox(height: 26),
        _ReglaCents(cents: objetivo == null ? null : _cents, afinado: afinado),
        const SizedBox(height: 8),
        SizedBox(
          height: 20,
          child: (objetivo != null && _hz != null)
              ? Text('${_hz!.toStringAsFixed(1)} Hz',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: scheme.onSurfaceVariant))
              : null,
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

/// El resultado del selector: la afinación base y cuántos semitonos se
/// transpone.
class _SeleccionAfinacion {
  const _SeleccionAfinacion(this.base, this.offset);
  final Afinacion base;
  final int offset;
}

/// El acceso a las afinaciones, en el propio título de la barra: el nombre de
/// la afinación actual con una flechita, y al tocarlo se abre el selector.
class _TituloAfinacion extends StatelessWidget {
  const _TituloAfinacion({required this.etiqueta, required this.onTap});

  final String etiqueta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                etiqueta,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Icon(Icons.expand_more_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

/// Las cuerdas de la afinación en fila: resaltada la activa, con visto las ya
/// afinadas y, en manual, tocables para elegir cuál afinar.
class _FilaCuerdas extends StatelessWidget {
  const _FilaCuerdas({
    required this.afinacion,
    required this.activa,
    required this.afinadas,
    this.onElegir,
  });

  final Afinacion afinacion;
  final int? activa;
  final Set<int> afinadas;
  final void Function(int)? onElegir;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (var i = 0; i < afinacion.cuerdas.length; i++)
          _ChipCuerda(
            nombre: nombreDeMidi(afinacion.cuerdas[i]),
            activa: i == activa,
            afinada: afinadas.contains(i),
            color: scheme.primary,
            onTap: onElegir == null ? null : () => onElegir!(i),
          ),
      ],
    );
  }
}

class _ChipCuerda extends StatelessWidget {
  const _ChipCuerda({
    required this.nombre,
    required this.activa,
    required this.afinada,
    required this.color,
    this.onTap,
  });

  final String nombre;
  final bool activa;
  final bool afinada;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final borde = activa
        ? color
        : (afinada ? AppTheme.teal : scheme.outlineVariant);
    final textoColor = activa
        ? (ThemeData.estimateBrightnessForColor(color) == Brightness.dark
            ? Colors.white
            : Colors.black)
        : (afinada ? AppTheme.teal : scheme.onSurfaceVariant);

    final chip = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: activa ? color : scheme.surfaceContainerHighest,
        shape: BoxShape.circle,
        border: Border.all(color: borde, width: (activa || afinada) ? 2 : 1),
      ),
      child: Text(
        nombre,
        style: theme.textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w700, color: textoColor),
      ),
    );

    final conVisto = Stack(
      clipBehavior: Clip.none,
      children: [
        chip,
        if (afinada && !activa)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.all(1),
              decoration: BoxDecoration(
                color: AppTheme.teal,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.surface, width: 1.5),
              ),
              child: const Icon(Icons.check_rounded,
                  color: Colors.white, size: 11),
            ),
          ),
      ],
    );

    if (onTap == null) return conVisto;
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: conVisto,
    );
  }
}

/// Interruptor entre detección automática de cuerda y elección manual.
class _ToggleAuto extends StatelessWidget {
  const _ToggleAuto({required this.auto, required this.onChanged});

  final bool auto;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<bool>(
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: const [
        ButtonSegment(
          value: true,
          label: Text('Automático'),
          icon: Icon(Icons.auto_mode_rounded, size: 18),
        ),
        ButtonSegment(
          value: false,
          label: Text('Manual'),
          icon: Icon(Icons.touch_app_rounded, size: 18),
        ),
      ],
      selected: {auto},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

/// Hoja de afinaciones en tres vistas: el **acceso rápido** (tus afinaciones a
/// mano, sin scroll), la **biblioteca** (todas las populares + las mías, donde
/// eliges cuáles tener a mano) y el **editor** (crear o ajustar una tuya). Lo
/// que se guarda pasa por [AfinacionRepository]; la selección se devuelve al
/// cerrar con "Usar esta afinación".
class _AfinacionSheet extends StatefulWidget {
  const _AfinacionSheet({
    required this.repo,
    required this.base,
    required this.offset,
  });

  final AfinacionRepository repo;
  final Afinacion base;
  final int offset;

  @override
  State<_AfinacionSheet> createState() => _AfinacionSheetState();
}

enum _Vista { rapidas, biblioteca, editor }

class _AfinacionSheetState extends State<_AfinacionSheet> {
  static const int _limiteOffset = 5; // ±2 tonos y medio

  _Vista _vista = _Vista.rapidas;

  /// Lo que se ha escrito en el buscador de la biblioteca.
  String _busca = '';

  /// Familia elegida en la biblioteca; null es "todas".
  String? _familia;

  late Afinacion _base; // la afinación elegida, sin transponer
  late int _offset;

  // Editor: id de la que se edita (null = nueva), nombre y notas en curso.
  String? _editId;
  final TextEditingController _nombreCtrl = TextEditingController();
  List<int> _notas = [];

  AfinacionRepository get _repo => widget.repo;

  @override
  void initState() {
    super.initState();
    _base = widget.base;
    _offset = widget.offset;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    super.dispose();
  }

  void _elegir(Afinacion a) {
    setState(() {
      _base = a;
      _offset = 0;
    });
  }

  void _confirmar() {
    Navigator.of(context).pop(_SeleccionAfinacion(_base, _offset));
  }

  Future<void> _toggleRapida(Afinacion a) async {
    final actuales = List<Afinacion>.from(_repo.rapidas);
    if (_repo.estaEnRapidas(a)) {
      actuales.removeWhere((x) => x.clave == a.clave);
    } else {
      actuales.add(a);
    }
    await _repo.fijarRapidas(actuales);
    if (mounted) setState(() {});
  }

  void _abrirEditorNuevo() {
    setState(() {
      _editId = null;
      _nombreCtrl.text = '';
      _notas = List<int>.from(afinacionesGuitarra.first.cuerdas);
      _vista = _Vista.editor;
    });
  }

  void _abrirEditorDe(Afinacion a) {
    setState(() {
      _editId = a.id;
      _nombreCtrl.text = a.nombre;
      _notas = List<int>.from(a.cuerdas);
      _vista = _Vista.editor;
    });
  }

  Future<void> _guardarMia() async {
    final nombre = _nombreCtrl.text.trim();
    final afinacion = Afinacion(
      nombre.isEmpty ? 'Mi afinación' : nombre,
      List<int>.from(_notas),
      id: _editId ?? const Uuid().v4(),
    );
    await _repo.guardarMia(afinacion);
    if (!mounted) return;
    setState(() {
      _base = afinacion;
      _offset = 0;
      _vista = _Vista.rapidas;
    });
  }

  Future<void> _borrarMia(Afinacion a) async {
    await _repo.borrarMia(a.id!);
    if (!mounted) return;
    setState(() {
      // Si estaba elegida, volvemos a la estándar.
      if (_base.clave == a.clave) {
        _base = afinacionesGuitarra.first;
        _offset = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Altura constante para las tres vistas. Antes la hoja medía lo que
    // midiera su contenido: las rápidas ocupaban media pantalla y la
    // biblioteca entera, y al moverte entre ellas la hoja daba un salto.
    final alto = MediaQuery.sizeOf(context).height;

    return SizedBox(
      height: alto * 0.86,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          child: Column(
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
              const SizedBox(height: 16),
              Expanded(
                child: switch (_vista) {
                  _Vista.rapidas => _vistaRapidas(theme, scheme),
                  _Vista.biblioteca => _vistaBiblioteca(theme, scheme),
                  _Vista.editor => _vistaEditor(theme, scheme),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// El esqueleto que comparten las tres vistas de la hoja: **cabecera y
  /// botón anclados, y solo el centro se desplaza**.
  ///
  /// Así el botón de acción está siempre en el mismo sitio, se vea lo que se
  /// vea, y nunca hay que bajar rodando para encontrarlo.
  Widget _armazon({
    required Widget cabecera,
    required Widget cuerpo,
    required Widget pie,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cabecera,
        const SizedBox(height: 14),
        Expanded(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: cuerpo,
          ),
        ),
        const SizedBox(height: 14),
        pie,
      ],
    );
  }

  // --- Vista: acceso rápido -------------------------------------------------

  /// Las afinaciones a mano, en púas. Todo cabe de una vez: nada de bajar
  /// rodando para encontrar el botón de confirmar.
  Widget _vistaRapidas(ThemeData theme, ColorScheme scheme) {
    final rapidas = _repo.rapidas;
    final activa = rapidas.where((a) => a.clave == _base.clave).firstOrNull;

    return _armazon(
      // Título y accesos en la misma línea: dos filas de botones abajo
      // costaban cien píxeles que no sobran.
      cabecera: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Afinación',
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  Text(
                    'Tócala para usarla.',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => setState(() => _vista = _Vista.biblioteca),
              icon: const Icon(Icons.library_music_rounded),
              tooltip: 'Biblioteca',
            ),
            IconButton(
              onPressed: _abrirEditorNuevo,
              icon: const Icon(Icons.add_rounded),
              tooltip: 'Crear afinación',
            ),
          ],
        ),
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _rejillaPuas(rapidas, anchoObjetivo: 108, onTap: _elegir),
          if (activa != null) ...[
            const SizedBox(height: 16),
            // La cuerda a cuerda de la elegida, en versión corta.
            ClavijeroAfinacion(
              cuerdas: activa.cuerdas,
              resaltado: true,
              compacto: true,
            ),
          ],
          const SizedBox(height: 16),
          _bloqueTransponer(theme, scheme),
        ],
      ),
      pie: FilledButton(
        onPressed: _confirmar,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
        child: const Text('Usar esta afinación'),
      ),
    );
  }

  /// Rejilla de púas que se reparte sola: calcula cuántas columnas caben para
  /// un ancho objetivo y les da a todas el mismo tamaño.
  Widget _rejillaPuas(
    List<Afinacion> lista, {
    required double anchoObjetivo,
    required void Function(Afinacion) onTap,
    bool conEstrella = false,
  }) {
    if (lista.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, c) {
        const hueco = 10.0;
        final columnas =
            ((c.maxWidth + hueco) / (anchoObjetivo + hueco)).floor().clamp(2, 6);
        final ancho = (c.maxWidth - hueco * (columnas - 1)) / columnas;
        return Wrap(
          // Centrada: con cinco púas en tres columnas, la última fila se
          // quedaba pegada a la izquierda y el bloque entero salía torcido.
          alignment: WrapAlignment.center,
          spacing: hueco,
          runSpacing: hueco,
          children: [
            for (final a in lista)
              PuaAfinacion(
                afinacion: a,
                activa: a.clave == _base.clave,
                ancho: ancho,
                onTap: () => onTap(a),
                onLongPress: a.esMia ? () => _menuMia(a) : null,
                enRapidas: conEstrella ? _repo.estaEnRapidas(a) : null,
                onEstrella: conEstrella ? () => _toggleRapida(a) : null,
              ),
          ],
        );
      },
    );
  }

  /// Editar o borrar una afinación tuya. Va en pulsación larga porque meter
  /// dos botones más dentro de la púa la convertía en un panel de mandos.
  Future<void> _menuMia(Afinacion a) async {
    final accion = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: Text('Editar "${a.nombre}"'),
              onTap: () => Navigator.pop(ctx, 'editar'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Borrar'),
              onTap: () => Navigator.pop(ctx, 'borrar'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || accion == null) return;
    if (accion == 'editar') {
      _abrirEditorDe(a);
    } else {
      await _borrarMia(a);
    }
  }

  // --- Vista: biblioteca ----------------------------------------------------

  /// La biblioteca: **buscador, filtros por familia y rejilla**.
  ///
  /// Antes era una lista larga con rótulos y tiles, y encontrar algo era bajar
  /// rodando hasta dar con ello. Con doce afinaciones de fábrica más las tuyas
  /// eso ya no vale: aquí escribes "drop", o tocas la familia, y lo tienes.
  Widget _vistaBiblioteca(ThemeData theme, ColorScheme scheme) {
    final todas = _repo.biblioteca;
    final busca = _busca.trim().toLowerCase();

    bool pasa(Afinacion a) {
      if (_familia == 'Mías' && !a.esMia) return false;
      if (_familia != null && _familia != 'Mías' && a.familia != _familia) {
        return false;
      }
      if (busca.isEmpty) return true;
      // Busca por nombre y también por las notas: "dadgad" o "d a d" valen.
      final notas =
          a.cuerdas.map(nombreDeMidi).join(' ').toLowerCase();
      return a.nombre.toLowerCase().contains(busca) ||
          notas.contains(busca) ||
          notas.replaceAll(' ', '').contains(busca);
    }

    final filtradas = todas.where(pasa).toList();
    final familias = <String?>[null, ...familiasAfinacion, 'Mías'];

    return _armazon(
      cabecera: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        _cabeceraConVolver(
          theme,
          'Biblioteca',
          'La estrella la deja a mano. Mantén pulsada una tuya para editarla.',
        ),
        const SizedBox(height: 14),
        TextField(
          onChanged: (v) => setState(() => _busca = v),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Buscar por nombre o por notas',
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            suffixIcon: _busca.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() => _busca = ''),
                    tooltip: 'Limpiar',
                  ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Los filtros en una tira horizontal: con cinco familias no caben en
        // una línea de móvil y partirlos en dos filas come alto.
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: familias.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final f = familias[i];
              final activa = _familia == f;
              return FilterChip(
                label: Text(f ?? 'Todas'),
                selected: activa,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(() => _familia = activa ? null : f),
              );
            },
          ),
        ),
        ],
      ),
      cuerpo: filtradas.isEmpty ?
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                Icon(Icons.search_off_rounded,
                    size: 34, color: scheme.onSurfaceVariant),
                const SizedBox(height: 10),
                Text(
                  'Nada con eso.',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Prueba con otro nombre, o créala tú.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          )
        : _rejillaPuas(
            filtradas,
            anchoObjetivo: 112,
            conEstrella: true,
            onTap: _elegir,
          ),
      pie: FilledButton.icon(
        onPressed: _abrirEditorNuevo,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Crear afinación'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
      ),
    );
  }

  // --- Vista: editor --------------------------------------------------------

  Widget _vistaEditor(ThemeData theme, ColorScheme scheme) {
    return _armazon(
      cabecera: _cabeceraConVolver(
        theme,
        _editId == null ? 'Nueva afinación' : 'Editar afinación',
        'Ponle nombre y ajusta cada cuerda.',
      ),
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        TextField(
          controller: _nombreCtrl,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Nombre',
            hintText: 'Mi afinación',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        _editorNotas(theme, scheme),
        ],
      ),
      pie: FilledButton.icon(
        onPressed: _guardarMia,
        icon: const Icon(Icons.check_rounded),
        label: const Text('Guardar'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
      ),
    );
  }

  Widget _editorNotas(ThemeData theme, ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Text(
            'De la 6ª (grave) a la 1ª (aguda)',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < _notas.length; i++)
            Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Text('${6 - i}ª',
                      style: theme.textTheme.titleSmall
                          ?.copyWith(color: scheme.onSurfaceVariant)),
                ),
                IconButton.filledTonal(
                  onPressed: _notas[i] > 28
                      ? () => setState(() => _notas[i]--)
                      : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                Expanded(
                  child: Center(
                    child: _NotaMini(
                        nombre: nombreDeMidi(_notas[i]), resaltado: true),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: _notas[i] < 72
                      ? () => setState(() => _notas[i]++)
                      : null,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // --- Piezas compartidas ---------------------------------------------------

  Widget _cabeceraConVolver(ThemeData theme, String titulo, String subtitulo) {
    final scheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          onPressed: () => setState(() => _vista = _Vista.rapidas),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Volver',
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(subtitulo,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bloqueTransponer(ThemeData theme, ColorScheme scheme) {
    final notas = _base.transportar(_offset).cuerdas;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.swap_vert_rounded, color: scheme.onSurfaceVariant),
              const SizedBox(width: 10),
              Text('Transponer',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: _offset > -_limiteOffset
                    ? () => setState(() => _offset--)
                    : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              Expanded(
                child: Text(
                  _offset == 0
                      ? 'Afinación original'
                      : etiquetaOffset(_offset),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              IconButton.filledTonal(
                onPressed: _offset < _limiteOffset
                    ? () => setState(() => _offset++)
                    : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final m in notas)
                _NotaMini(nombre: nombreDeMidi(m), resaltado: _offset != 0),
            ],
          ),
        ],
      ),
    );
  }
}

/// Un cuadrito con el nombre de una nota, para las vistas previas.
class _NotaMini extends StatelessWidget {
  const _NotaMini({required this.nombre, required this.resaltado});

  final String nombre;
  final bool resaltado;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: resaltado
            ? scheme.primary.withValues(alpha: 0.16)
            : scheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: resaltado ? scheme.primary : scheme.outlineVariant),
      ),
      child: Text(
        nombre,
        style: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: resaltado ? scheme.primary : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// La nota grande en un círculo que cambia de color según el estado y se ilumina
/// en verde con su visto al afinar.
class _NotaCircular extends StatelessWidget {
  const _NotaCircular({
    required this.nota,
    required this.color,
    required this.afinado,
    required this.activo,
  });

  final String nota;
  final Color color;
  final bool afinado;
  final bool activo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 172,
      height: 172,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: afinado
            ? AppTheme.teal.withValues(alpha: 0.14)
            : scheme.surfaceContainerHighest,
        border: Border.all(
          color: activo ? color : scheme.outlineVariant,
          width: 3,
        ),
        boxShadow: afinado
            ? [
                BoxShadow(
                  color: AppTheme.teal.withValues(alpha: 0.35),
                  blurRadius: 26,
                ),
              ]
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            nota,
            style: theme.textTheme.displayLarge
                ?.copyWith(color: color, fontSize: 76, height: 1),
          ),
          if (afinado)
            const Positioned(
              top: 20,
              child: Icon(Icons.check_circle_rounded,
                  color: AppTheme.teal, size: 26),
            ),
        ],
      ),
    );
  }
}

/// La regla de cents: cuánto te desvías, con un punto que se mueve, ♭ a la
/// izquierda y ♯ a la derecha, y el número de cents encima.
class _ReglaCents extends StatelessWidget {
  const _ReglaCents({required this.cents, required this.afinado});

  final double? cents;
  final bool afinado;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final activo = cents != null;
    final color = !activo
        ? scheme.onSurfaceVariant
        : (afinado ? AppTheme.teal : scheme.primary);
    final c = (cents ?? 0).clamp(-50.0, 50.0);

    return Column(
      children: [
        SizedBox(
          height: 22,
          child: Text(
            activo ? '${c > 0 ? '+' : ''}${c.round()} cents' : '',
            style: theme.textTheme.labelLarge
                ?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text('♭',
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(width: 12),
            Expanded(
              child: LayoutBuilder(
                builder: (context, cons) {
                  final w = cons.maxWidth;
                  final pos = w / 2 + (c / 50) * (w / 2 - 11);
                  return SizedBox(
                    height: 32,
                    child: Stack(
                      children: [
                        Align(
                          child: Container(
                            height: 6,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: scheme.outlineVariant,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        Align(
                          child: Container(
                            width: 2,
                            height: 18,
                            color: afinado ? AppTheme.teal : scheme.outline,
                          ),
                        ),
                        if (activo)
                          Positioned(
                            left: pos - 11,
                            top: 5,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 90),
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.45),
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
              ),
            ),
            const SizedBox(width: 12),
            Text('♯',
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: scheme.onSurfaceVariant)),
          ],
        ),
      ],
    );
  }
}
