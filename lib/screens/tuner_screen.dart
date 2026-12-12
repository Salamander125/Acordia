import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';

import '../audio/deteccion_tono.dart';
import '../audio/filtros.dart';
import '../models/afinacion.dart';
import '../theme/app_theme.dart';
import '../widgets/app_background.dart';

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
            child: _AfinacionSheet(base: _base, offset: _offset),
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

/// Hoja para elegir afinación: presets, transposición por semitonos y un editor
/// para crear la tuya.
class _AfinacionSheet extends StatefulWidget {
  const _AfinacionSheet({required this.base, required this.offset});

  final Afinacion base;
  final int offset;

  @override
  State<_AfinacionSheet> createState() => _AfinacionSheetState();
}

class _AfinacionSheetState extends State<_AfinacionSheet> {
  static const int _limiteOffset = 5; // ±2 tonos y medio

  late Afinacion _base;
  late int _offset;
  bool _custom = false;
  late List<int> _notas;

  @override
  void initState() {
    super.initState();
    _custom = !afinacionesGuitarra.any((a) => a.nombre == widget.base.nombre);
    _base = _custom ? afinacionesGuitarra.first : widget.base;
    _offset = widget.offset;
    _notas = List<int>.from(widget.base.cuerdas);
  }

  Afinacion get _resultadoBase =>
      _custom ? Afinacion('Personalizada', List<int>.from(_notas)) : _base;

  void _confirmar() {
    Navigator.of(context).pop(
      _SeleccionAfinacion(_resultadoBase, _custom ? 0 : _offset),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 12, 16, MediaQuery.of(context).viewInsets.bottom + 16),
        child: SingleChildScrollView(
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text('Afinación',
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Elige una, transpórtala o créate la tuya.',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 18),

              // Afinaciones, como fichas con sus notas a la vista.
              for (final a in afinacionesGuitarra) ...[
                _TileAfinacion(
                  nombre: a.nombre,
                  notas: a.cuerdas,
                  selected: !_custom && _base.nombre == a.nombre,
                  onTap: () => setState(() {
                    _custom = false;
                    _base = a;
                  }),
                ),
                const SizedBox(height: 8),
              ],

              // Transposición sobre la afinación elegida.
              if (!_custom) ...[
                const SizedBox(height: 4),
                _bloqueTransponer(theme, scheme),
                const SizedBox(height: 12),
              ],

              // Crear la tuya.
              _TileAfinacion(
                nombre: 'Crear la mía',
                notas: _custom ? _notas : null,
                selected: _custom,
                icono: Icons.piano_rounded,
                onTap: () => setState(() {
                  _notas = List<int>.from(_resultadoBase.cuerdas);
                  _custom = true;
                }),
              ),
              if (_custom) ...[
                const SizedBox(height: 12),
                _editorCustom(theme, scheme),
              ],

              const SizedBox(height: 22),
              FilledButton(
                onPressed: _confirmar,
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50)),
                child: const Text('Usar esta afinación'),
              ),
            ],
          ),
        ),
      ),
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

  Widget _editorCustom(ThemeData theme, ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Text(
            'Ajusta cada cuerda, de la 6ª a la 1ª',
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
}

/// Una ficha de afinación: el nombre y, debajo, sus notas en cuadritos.
class _TileAfinacion extends StatelessWidget {
  const _TileAfinacion({
    required this.nombre,
    required this.selected,
    required this.onTap,
    this.notas,
    this.icono,
  });

  final String nombre;
  final bool selected;
  final VoidCallback onTap;
  final List<int>? notas;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = scheme.primary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? Color.lerp(scheme.surface, accent, 0.14)
                : scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? accent : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              if (icono != null) ...[
                Icon(icono,
                    color: selected ? accent : scheme.onSurfaceVariant),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(nombre,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    if (notas != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final m in notas!)
                            Padding(
                              padding: const EdgeInsets.only(right: 5),
                              child: _NotaMini(
                                  nombre: nombreDeMidi(m), resaltado: selected),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, color: accent),
            ],
          ),
        ),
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
