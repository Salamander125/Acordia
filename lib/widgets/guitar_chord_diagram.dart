import 'package:flutter/material.dart';

import '../models/chord_voicing.dart';

/// Diagrama de mástil de guitarra para una posición concreta ([GuitarVoicing]).
///
/// Dibuja las 6 cuerdas (la 6ª/grave a la izquierda), los trastes, los puntos
/// con el número de dedo, el arco de cejilla y, sobre la cejuela, las marcas de
/// cuerda al aire (O) o muteada (X). El número de cada traste va siempre a la
/// izquierda, para que nunca haya duda de en qué traste cae cada punto.
class GuitarChordDiagram extends StatelessWidget {
  const GuitarChordDiagram({
    super.key,
    required this.voicing,
    this.width = 220,
  });

  final GuitarVoicing voicing;
  final double width;

  static const double _leftPad = 30;
  static const double _rightPad = 12;
  static const double _markerArea = 26;
  static const double _bottomPad = 8;
  static const int _strings = 6;

  int get _fretsShown {
    var maxFret = 4;
    for (final f in voicing.frets) {
      if (f > maxFret) maxFret = f;
    }
    for (final b in voicing.barres) {
      if (b > maxFret) maxFret = b;
    }
    return maxFret;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colSpacing = (width - _leftPad - _rightPad) / (_strings - 1);
    final rowSpacing = colSpacing * 1.15;
    final height = _markerArea + rowSpacing * _fretsShown + _bottomPad;

    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _GuitarDiagramPainter(
          voicing: voicing,
          fretsShown: _fretsShown,
          line: scheme.onSurfaceVariant,
          nut: scheme.onSurface,
          dot: scheme.primary,
          onDot: scheme.onPrimary,
          marker: scheme.onSurfaceVariant,
          muted: scheme.error,
          label: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _GuitarDiagramPainter extends CustomPainter {
  _GuitarDiagramPainter({
    required this.voicing,
    required this.fretsShown,
    required this.line,
    required this.nut,
    required this.dot,
    required this.onDot,
    required this.marker,
    required this.muted,
    required this.label,
  });

  final GuitarVoicing voicing;
  final int fretsShown;
  final Color line;
  final Color nut;
  final Color dot;
  final Color onDot;
  final Color marker;
  final Color muted;
  final Color label;

  static const double _leftPad = GuitarChordDiagram._leftPad;
  static const double _rightPad = GuitarChordDiagram._rightPad;
  static const double _markerArea = GuitarChordDiagram._markerArea;
  static const int _strings = GuitarChordDiagram._strings;

  @override
  void paint(Canvas canvas, Size size) {
    final gridWidth = size.width - _leftPad - _rightPad;
    final colSpacing = gridWidth / (_strings - 1);
    final gridTop = _markerArea;
    final rowSpacing = (size.height - gridTop - GuitarChordDiagram._bottomPad) /
        fretsShown;

    double stringX(int i) => _leftPad + i * colSpacing;
    double fretLineY(int j) => gridTop + j * rowSpacing;

    final linePaint = Paint()
      ..color = line
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final isOpenPosition = voicing.baseFret <= 1;

    // Líneas de traste (horizontales).
    for (var j = 0; j <= fretsShown; j++) {
      final isNut = j == 0 && isOpenPosition;
      canvas.drawLine(
        Offset(stringX(0), fretLineY(j)),
        Offset(stringX(_strings - 1), fretLineY(j)),
        isNut
            ? (Paint()
              ..color = nut
              ..strokeWidth = 5
              ..strokeCap = StrokeCap.square)
            : linePaint,
      );
    }

    // Cuerdas (verticales).
    for (var i = 0; i < _strings; i++) {
      canvas.drawLine(
        Offset(stringX(i), fretLineY(0)),
        Offset(stringX(i), fretLineY(fretsShown)),
        linePaint,
      );
    }

    // Número de cada traste a la izquierda, siempre: así nunca hay duda de en
    // qué traste cae cada punto (en posición abierta son 1,2,3…; si empieza más
    // arriba, se cuenta desde el traste base).
    for (var j = 1; j <= fretsShown; j++) {
      final fret = isOpenPosition ? j : voicing.baseFret + j - 1;
      _text(
        canvas,
        '$fret',
        Offset(_leftPad * 0.42, fretLineY(j - 1) + rowSpacing * 0.5),
        rowSpacing * 0.3,
        label,
      );
    }

    final dotRadius = colSpacing * 0.33;

    // Arco(s) de cejilla: una barra que une las cuerdas pisadas en ese traste.
    final barrePaint = Paint()..color = dot;
    for (final b in voicing.barres) {
      final strings = <int>[];
      for (var i = 0; i < _strings; i++) {
        if (voicing.frets[i] == b) strings.add(i);
      }
      if (strings.isEmpty) continue;
      final left = stringX(strings.first);
      final right = stringX(strings.last);
      final y = fretLineY(b - 1) + rowSpacing * 0.5;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTRB(left - dotRadius, y - dotRadius, right + dotRadius,
            y + dotRadius),
        Radius.circular(dotRadius),
      );
      canvas.drawRRect(rect, barrePaint);
    }

    // Puntos de dedo y marcas sobre la cejuela.
    final dotPaint = Paint()..color = dot;
    for (var i = 0; i < _strings; i++) {
      final f = voicing.frets[i];
      final x = stringX(i);
      if (f > 0) {
        final y = fretLineY(f - 1) + rowSpacing * 0.5;
        canvas.drawCircle(Offset(x, y), dotRadius, dotPaint);
        final finger = voicing.fingers.length > i ? voicing.fingers[i] : 0;
        if (finger > 0) {
          _text(canvas, '$finger', Offset(x, y), dotRadius * 1.15, onDot,
              bold: true);
        }
      } else if (f == 0) {
        _circleMarker(canvas, Offset(x, _markerArea * 0.5), dotRadius * 0.5,
            marker);
      } else {
        _text(canvas, '×', Offset(x, _markerArea * 0.5), dotRadius * 1.5,
            muted, bold: true);
      }
    }
  }

  void _circleMarker(Canvas canvas, Offset center, double r, Color color) {
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _text(Canvas canvas, String s, Offset center, double fontSize,
      Color color,
      {bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.bold : FontWeight.w600,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _GuitarDiagramPainter old) =>
      old.voicing != voicing ||
      old.dot != dot ||
      old.line != line ||
      old.nut != nut;
}
