import 'package:flutter/material.dart';

import '../models/chord.dart';
import '../models/chord_voicing.dart';

/// Diagrama de teclado de piano para una posición ([PianoVoicing]).
///
/// Dibuja un teclado que abarca las octavas justas para contener las notas de
/// la posición y resalta las teclas que se pulsan. Si el dato de digitación es
/// un dedo limpio (1-5) muestra el número sobre la tecla.
class PianoChordDiagram extends StatelessWidget {
  const PianoChordDiagram({
    super.key,
    required this.voicing,
    this.width = 300,
    this.height = 120,
  });

  final PianoVoicing voicing;
  final double width;
  final double height;

  static const Set<int> _whitePcs = {0, 2, 4, 5, 7, 9, 11};

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _PianoDiagramPainter(
          voicing: voicing,
          highlight: scheme.primary,
          onHighlight: scheme.onPrimary,
          border: scheme.outlineVariant,
        ),
      ),
    );
  }

  static bool isWhite(int midi) => _whitePcs.contains(midi % 12);
}

class _PianoDiagramPainter extends CustomPainter {
  _PianoDiagramPainter({
    required this.voicing,
    required this.highlight,
    required this.onHighlight,
    required this.border,
  });

  final PianoVoicing voicing;
  final Color highlight;
  final Color onHighlight;
  final Color border;

  static const Color _whiteKey = Color(0xFFFAFAFA);
  static const Color _blackKey = Color(0xFF242424);

  @override
  void paint(Canvas canvas, Size size) {
    final midi = voicing.midi;
    if (midi.isEmpty) return;

    final low = midi.reduce((a, b) => a < b ? a : b);
    final high = midi.reduce((a, b) => a > b ? a : b);
    // Octavas completas: desde el Do igual o inferior al Si igual o superior.
    final startC = low - (low % 12);
    final endB = high + (11 - (high % 12));

    final pressed = midi.toSet();
    final pcToFinger = _fingerByPitchClass();

    // Teclas blancas en orden.
    final whiteMidis = <int>[];
    for (var m = startC; m <= endB; m++) {
      if (PianoChordDiagram.isWhite(m)) whiteMidis.add(m);
    }
    if (whiteMidis.isEmpty) return;

    final whiteW = size.width / whiteMidis.length;
    final whiteH = size.height;
    final blackW = whiteW * 0.6;
    final blackH = whiteH * 0.62;

    final borderPaint = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final whiteIndex = <int, int>{};
    for (var i = 0; i < whiteMidis.length; i++) {
      whiteIndex[whiteMidis[i]] = i;
    }

    // Teclas blancas.
    for (var i = 0; i < whiteMidis.length; i++) {
      final m = whiteMidis[i];
      final rect = Rect.fromLTWH(i * whiteW, 0, whiteW, whiteH);
      final on = pressed.contains(m);
      canvas.drawRect(rect, Paint()..color = on ? highlight : _whiteKey);
      canvas.drawRect(rect, borderPaint);
      if (on) {
        final finger = pcToFinger[m % 12];
        if (finger != null) {
          _text(canvas, finger, Offset(rect.center.dx, whiteH - whiteW * 0.55),
              whiteW * 0.5, onHighlight);
        }
      }
    }

    // Teclas negras (encima).
    for (var m = startC; m <= endB; m++) {
      if (PianoChordDiagram.isWhite(m)) continue;
      final leftWhite = whiteIndex[m - 1];
      if (leftWhite == null) continue;
      final cx = (leftWhite + 1) * whiteW;
      final rect = Rect.fromLTWH(cx - blackW / 2, 0, blackW, blackH);
      final on = pressed.contains(m);
      canvas.drawRect(rect, Paint()..color = on ? highlight : _blackKey);
      canvas.drawRect(rect, borderPaint);
      if (on) {
        final finger = pcToFinger[m % 12];
        if (finger != null) {
          _text(canvas, finger, Offset(rect.center.dx, blackH - blackW * 0.7),
              blackW * 0.62, onHighlight);
        }
      }
    }
  }

  /// Mapa clase de altura -> dedo (1-5), a partir de las notas y dedos de la
  /// posición. Ignora valores de dedo que no sean un dígito limpio.
  Map<int, String> _fingerByPitchClass() {
    final map = <int, String>{};
    final keys = voicing.keys;
    final fingers = voicing.fingers;
    for (var i = 0; i < keys.length && i < fingers.length; i++) {
      final pc = pitchClassOf(keys[i]);
      if (pc == null) continue;
      final digit = RegExp(r'[1-5]').firstMatch(fingers[i])?.group(0);
      if (digit != null) map[pc] = digit;
    }
    return map;
  }

  void _text(Canvas canvas, String s, Offset center, double fontSize,
      Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _PianoDiagramPainter old) =>
      old.voicing != voicing || old.highlight != highlight;
}
