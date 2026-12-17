/// Las mascotas del dial de dificultad: una carita por nivel, dibujada a mano
/// con [CustomPainter].
///
/// Por qué existen: una barra de progreso te dice *cuánto*, pero no te dice
/// *qué te espera*. Un dibujo sí. Subir de nivel debe dar un poco de respeto y
/// un poco de risa, y eso se consigue con un personaje que se va calentando:
/// empieza tranquilo y acaba siendo un diablo con cuernos.
///
/// El villano del nivel 5 no es casual: **el Fa con cejilla** es la primera
/// pared contra la que choca todo el que empieza con la guitarra, y su cejilla
/// es la sonrisa del bicho. El nivel 6 es el mismo diablo, pero coronado y
/// moviéndose por el mástil.
///
/// Todo son formas y trazos: ni una fuente, ni un PNG. Así escala a cualquier
/// tamaño, pesa cero y se tiñe con el tema.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Cuántas mascotas hay definidas (una por peldaño del dial).
const int mascotasNivel = 6;

/// La carita del nivel [nivel] (1..[mascotasNivel]).
class MascotaNivel extends StatelessWidget {
  const MascotaNivel({super.key, required this.nivel, this.size = 56});

  final int nivel;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _MascotaPainter(nivel: nivel)),
    );
  }
}

/// Paleta de cada nivel: va de lo frío y amable a lo caliente y peligroso, para
/// que el color diga la dificultad incluso antes de mirar el dibujo.
const List<List<Color>> _paletas = [
  [Color(0xFF5BD6A8), Color(0xFF2FB98A)], // 1 calma
  [Color(0xFF4FC9D6), Color(0xFF2E9FC4)], // 2 séptimas
  [Color(0xFF7D9BF2), Color(0xFF5B6FE0)], // 3 color
  [Color(0xFFFFC94D), Color(0xFFF5A524)], // 4 power
  [Color(0xFFF2703F), Color(0xFFD8341F)], // 5 el Fa
  [Color(0xFF9B3BD6), Color(0xFF5E1B9E)], // 6 jefe final
];

class _MascotaPainter extends CustomPainter {
  _MascotaPainter({required this.nivel});

  final int nivel;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final n = nivel.clamp(1, mascotasNivel);
    final paleta = _paletas[n - 1];

    // La cabeza se asienta un poco baja, para dejar aire a cuernos y coronas.
    final centro = Offset(s * 0.5, s * 0.545);
    final r = s * 0.315;

    // Adornos que van DETRÁS de la cabeza.
    if (n == 6) _llamas(canvas, centro, r, paleta);
    if (n >= 5) _cuernos(canvas, centro, r, paleta.last);

    _cabeza(canvas, centro, r, paleta);

    switch (n) {
      case 1: // Tranquilo: ojos grandes y sonrisa de oreja a oreja.
        _ojos(canvas, centro, r);
        _sonrisa(canvas, centro, r, apertura: 0.52);
      case 2: // Pícaro: un guiño, que las séptimas tienen retranca.
        _ojos(canvas, centro, r, guinoDerecho: true);
        _sonrisa(canvas, centro, r, apertura: 0.46);
        _nota(canvas, Offset(s * 0.84, s * 0.22), s * 0.15);
      case 3: // Con gafas: el color y el adorno molan.
        _gafas(canvas, centro, r);
        _sonrisa(canvas, centro, r, apertura: 0.34);
        _chispas(canvas, s);
      case 4: // Rockero: boca abierta gritando y un rayo al lado.
        _ojos(canvas, centro, r);
        _bocaAbierta(canvas, centro, r);
        _rayo(canvas, Offset(s * 0.85, s * 0.30), s * 0.2);
      case 5: // El diablo del Fa: cejas duras, cejilla por sonrisa y su letra.
        _cejas(canvas, centro, r);
        _ojos(canvas, centro, r, radio: 0.085, enfadado: true);
        _cejilla(canvas, centro, r);
        _insigniaF(canvas, s);
      case 6: // El jefe: lo mismo, pero la cejilla se mueve por el mástil.
        _cejas(canvas, centro, r);
        _ojos(canvas, centro, r, radio: 0.085, enfadado: true);
        _cejilla(canvas, centro, r, conFlechas: true);
    }
  }

  @override
  bool shouldRepaint(covariant _MascotaPainter old) => old.nivel != nivel;
}

// ---------------------------------------------------------------------------
// Piezas del dibujo. Cada una se apaña con el centro y el radio de la cabeza,
// así que todo encaja a cualquier tamaño.
// ---------------------------------------------------------------------------

void _cabeza(Canvas canvas, Offset c, double r, List<Color> paleta) {
  final rect = Rect.fromCircle(center: c, radius: r);
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: paleta,
      ).createShader(rect),
  );
  // Un brillo arriba a la izquierda: le da volumen sin recargar.
  canvas.drawCircle(
    c.translate(-r * 0.34, -r * 0.4),
    r * 0.42,
    Paint()..color = Colors.white.withValues(alpha: 0.18),
  );
}

void _ojos(
  Canvas canvas,
  Offset c,
  double r, {
  bool guinoDerecho = false,
  double radio = 0.11,
  bool enfadado = false,
}) {
  final blanco = Paint()..color = Colors.white;
  final dy = enfadado ? -r * 0.06 : -r * 0.14;
  final dx = r * 0.38;
  final rr = r * radio / 0.11 * 0.11;

  canvas.drawCircle(c.translate(-dx, dy), rr, blanco);
  if (guinoDerecho) {
    // El ojo cerrado es un arco, no una raya: parece que sonríe también.
    final rect = Rect.fromCircle(center: c.translate(dx, dy), radius: rr * 1.2);
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.085
        ..strokeCap = StrokeCap.round,
    );
  } else {
    canvas.drawCircle(c.translate(dx, dy), rr, blanco);
  }
}

void _cejas(Canvas canvas, Offset c, double r) {
  final p = Paint()
    ..color = Colors.white
    ..strokeWidth = r * 0.14
    ..strokeCap = StrokeCap.round;
  // Caídas hacia dentro: es el gesto universal de "malas intenciones".
  canvas.drawLine(
    c.translate(-r * 0.62, -r * 0.46),
    c.translate(-r * 0.14, -r * 0.24),
    p,
  );
  canvas.drawLine(
    c.translate(r * 0.62, -r * 0.46),
    c.translate(r * 0.14, -r * 0.24),
    p,
  );
}

void _gafas(Canvas canvas, Offset c, double r) {
  final p = Paint()..color = const Color(0xFF1B1F2A);
  final y = c.dy - r * 0.12;
  for (final dx in [-r * 0.40, r * 0.40]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(c.dx + dx, y),
          width: r * 0.58,
          height: r * 0.44,
        ),
        Radius.circular(r * 0.16),
      ),
      p,
    );
  }
  // El puente de las gafas.
  canvas.drawLine(
    Offset(c.dx - r * 0.12, y),
    Offset(c.dx + r * 0.12, y),
    Paint()
      ..color = const Color(0xFF1B1F2A)
      ..strokeWidth = r * 0.1,
  );
}

void _sonrisa(Canvas canvas, Offset c, double r, {double apertura = 0.5}) {
  final rect = Rect.fromCenter(
    center: c.translate(0, r * 0.18),
    width: r * 1.05,
    height: r * 0.95,
  );
  canvas.drawArc(
    rect,
    math.pi * (0.5 - apertura / 2),
    math.pi * apertura,
    false,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.14
      ..strokeCap = StrokeCap.round,
  );
}

void _bocaAbierta(Canvas canvas, Offset c, double r) {
  final rect = Rect.fromCenter(
    center: c.translate(0, r * 0.34),
    width: r * 0.62,
    height: r * 0.56,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(r * 0.2)),
    Paint()..color = Colors.white,
  );
}

/// La sonrisa del diablo **es una cejilla**: una barra que cruza el mástil de
/// lado a lado, con las cuerdas pisadas debajo.
void _cejilla(Canvas canvas, Offset c, double r, {bool conFlechas = false}) {
  final y = c.dy + r * 0.3;
  final x0 = c.dx - r * 0.56;
  final x1 = c.dx + r * 0.56;

  // Las cuerdas, por detrás de la barra.
  final cuerda = Paint()
    ..color = Colors.white.withValues(alpha: 0.45)
    ..strokeWidth = r * 0.045;
  for (var i = 0; i < 4; i++) {
    final x = x0 + (x1 - x0) * i / 3;
    canvas.drawLine(Offset(x, y - r * 0.2), Offset(x, y + r * 0.26), cuerda);
  }

  // La barra: el dedo cruzado, que aquí hace de boca apretada.
  canvas.drawLine(
    Offset(x0, y),
    Offset(x1, y),
    Paint()
      ..color = Colors.white
      ..strokeWidth = r * 0.2
      ..strokeCap = StrokeCap.round,
  );

  if (conFlechas) {
    // "Móviles": la misma forma se desliza por el mástil.
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = r * 0.09
      ..strokeCap = StrokeCap.round;
    for (final lado in [-1.0, 1.0]) {
      final x = c.dx + lado * r * 0.86;
      canvas.drawLine(Offset(x - lado * r * 0.1, y - r * 0.1),
          Offset(x + lado * r * 0.06, y), p);
      canvas.drawLine(Offset(x - lado * r * 0.1, y + r * 0.1),
          Offset(x + lado * r * 0.06, y), p);
    }
  }
}

void _cuernos(Canvas canvas, Offset c, double r, Color color) {
  final p = Paint()..color = color;
  for (final lado in [-1.0, 1.0]) {
    // Cuernos grandes y curvados: a tamaño de icono, dos bultitos sobre la
    // cabeza no se leen como cuernos, se leen como una mancha.
    final path = Path()
      ..moveTo(c.dx + lado * r * 0.30, c.dy - r * 0.88)
      ..quadraticBezierTo(
        c.dx + lado * r * 0.72,
        c.dy - r * 1.72,
        c.dx + lado * r * 1.18,
        c.dy - r * 1.70,
      )
      ..quadraticBezierTo(
        c.dx + lado * r * 0.92,
        c.dy - r * 1.20,
        c.dx + lado * r * 0.80,
        c.dy - r * 0.62,
      )
      ..close();
    canvas.drawPath(path, p);
  }
}

void _llamas(Canvas canvas, Offset c, double r, List<Color> paleta) {
  // Pocas y gordas, y solo por el arco de abajo: arriba están los cuernos y si
  // se juntan las dos cosas no se entiende ninguna.
  final p = Paint()
    ..shader = RadialGradient(
      colors: [
        const Color(0xFFFFC94D),
        const Color(0xFFE8643C),
      ],
    ).createShader(Rect.fromCircle(center: c, radius: r * 1.9));
  for (var i = 0; i < 7; i++) {
    final a = math.pi * (0.08 + 0.84 * i / 6); // en pantalla, y crece hacia abajo
    final largo = r * (1.6 + (i.isOdd ? 0.3 : 0));
    final dir = Offset(math.cos(a), math.sin(a));
    final punta = c + dir * largo;
    final lateral = Offset(-dir.dy, dir.dx) * (r * 0.3);
    final path = Path()
      ..moveTo(c.dx + dir.dx * r * 0.8 + lateral.dx,
          c.dy + dir.dy * r * 0.8 + lateral.dy)
      ..quadraticBezierTo(
        punta.dx + lateral.dx * 0.5,
        punta.dy + lateral.dy * 0.5,
        punta.dx,
        punta.dy,
      )
      ..quadraticBezierTo(
        punta.dx - lateral.dx * 0.5,
        punta.dy - lateral.dy * 0.5,
        c.dx + dir.dx * r * 0.8 - lateral.dx,
        c.dy + dir.dy * r * 0.8 - lateral.dy,
      )
      ..close();
    canvas.drawPath(path, p);
  }
}

void _rayo(Canvas canvas, Offset pos, double h) {
  final path = Path()
    ..moveTo(pos.dx + h * 0.18, pos.dy - h * 0.5)
    ..lineTo(pos.dx - h * 0.22, pos.dy + h * 0.06)
    ..lineTo(pos.dx + h * 0.02, pos.dy + h * 0.06)
    ..lineTo(pos.dx - h * 0.14, pos.dy + h * 0.5)
    ..lineTo(pos.dx + h * 0.26, pos.dy - h * 0.04)
    ..lineTo(pos.dx + h * 0.02, pos.dy - h * 0.04)
    ..close();
  canvas.drawPath(path, Paint()..color = const Color(0xFFFFC94D));
}

void _nota(Canvas canvas, Offset pos, double h) {
  final p = Paint()..color = const Color(0xFF2E9FC4);
  canvas.drawOval(
    Rect.fromCenter(center: pos, width: h * 0.78, height: h * 0.6),
    p,
  );
  canvas.drawLine(
    Offset(pos.dx + h * 0.36, pos.dy - h * 0.06),
    Offset(pos.dx + h * 0.36, pos.dy - h * 1.0),
    p..strokeWidth = h * 0.17,
  );
}

void _chispas(Canvas canvas, double s) {
  final p = Paint()
    ..color = const Color(0xFF7D9BF2)
    ..strokeWidth = s * 0.03
    ..strokeCap = StrokeCap.round;
  for (final punto in [
    Offset(s * 0.86, s * 0.22),
    Offset(s * 0.14, s * 0.2),
    Offset(s * 0.9, s * 0.56),
  ]) {
    final b = s * 0.062;
    final estrella = Path()
      ..moveTo(punto.dx, punto.dy - b)
      ..quadraticBezierTo(punto.dx, punto.dy, punto.dx + b, punto.dy)
      ..quadraticBezierTo(punto.dx, punto.dy, punto.dx, punto.dy + b)
      ..quadraticBezierTo(punto.dx, punto.dy, punto.dx - b, punto.dy)
      ..quadraticBezierTo(punto.dx, punto.dy, punto.dx, punto.dy - b)
      ..close();
    canvas.drawPath(estrella, p..style = PaintingStyle.fill);
  }
}

/// La insignia del villano: una F dibujada a trazos, sin fuentes.
void _insigniaF(Canvas canvas, double s) {
  final caja = Rect.fromCenter(
    center: Offset(s * 0.835, s * 0.835),
    width: s * 0.3,
    height: s * 0.3,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(caja, Radius.circular(s * 0.09)),
    Paint()..color = const Color(0xFF1B1F2A),
  );
  final p = Paint()
    ..color = Colors.white
    ..strokeWidth = s * 0.038
    ..strokeCap = StrokeCap.round;
  final x = caja.left + caja.width * 0.34;
  canvas.drawLine(
    Offset(x, caja.top + caja.height * 0.24),
    Offset(x, caja.bottom - caja.height * 0.2),
    p,
  );
  canvas.drawLine(
    Offset(x, caja.top + caja.height * 0.26),
    Offset(caja.right - caja.width * 0.24, caja.top + caja.height * 0.26),
    p,
  );
  canvas.drawLine(
    Offset(x, caja.center.dy),
    Offset(caja.right - caja.width * 0.32, caja.center.dy),
    p,
  );
}
