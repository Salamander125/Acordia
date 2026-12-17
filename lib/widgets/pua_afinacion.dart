/// Una afinación **con forma de púa**.
///
/// La idea es de las maquetas y es buena: la púa es el objeto que tienes en la
/// mano, se reconoce al instante y no la usa ninguna otra app. Aquí va en
/// nuestra paleta —nada de neón cian— y, sobre todo, **lleva información
/// dentro**: las notas de la afinación, con las que cambian respecto a la
/// estándar marcadas en color. Así elegir un Drop D no es elegir un nombre
/// bonito, es ver que solo baja la cuerda gorda.
///
/// Se dibuja entera con un `Path`: ni imágenes ni recortes raros.
library;

import 'package:flutter/material.dart';

import '../models/afinacion.dart';
import '../theme/app_theme.dart';

/// Color e icono de cada familia de afinaciones. Dan identidad sin salirse del
/// mundo de la app.
({Color color, IconData icono}) selloFamilia(Afinacion a) {
  if (a.esMia) {
    return (color: AppTheme.copper, icono: Icons.handyman_rounded);
  }
  return switch (a.familia) {
    'Estándar' => (color: AppTheme.teal, icono: Icons.center_focus_strong_rounded),
    'Drop' => (color: const Color(0xFF5B9BE8), icono: Icons.bolt_rounded),
    'Abiertas' => (color: const Color(0xFF4FC9A8), icono: Icons.waves_rounded),
    'Modales' => (color: const Color(0xFF9B7BE0), icono: Icons.auto_awesome_rounded),
    _ => (color: AppTheme.copper, icono: Icons.tune_rounded),
  };
}

class PuaAfinacion extends StatelessWidget {
  const PuaAfinacion({
    super.key,
    required this.afinacion,
    required this.activa,
    this.onTap,
    this.onLongPress,
    this.enRapidas,
    this.onEstrella,
    this.ancho = 150,
    this.referencia = const [40, 45, 50, 55, 59, 64],
  });

  final Afinacion afinacion;
  final bool activa;
  final VoidCallback? onTap;

  /// Atajo para editar o borrar las tuyas, sin ensuciar la púa con botones.
  final VoidCallback? onLongPress;

  /// Si se pasa, la púa lleva una estrella en la punta para tenerla a mano.
  /// La punta es la única zona ancha que queda libre.
  final bool? enRapidas;
  final VoidCallback? onEstrella;

  final double ancho;

  /// Con qué se compara para marcar lo que cambia (por defecto, la estándar).
  final List<int> referencia;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sello = selloFamilia(afinacion);
    final alto = ancho * 1.16;

    return Semantics(
      button: onTap != null,
      selected: activa,
      label: '${afinacion.nombre}, afinación',
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          width: ancho,
          height: alto,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _PintorPua(color: sello.color, activa: activa),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  // La púa se estrecha abajo: el texto vive en la mitad ancha.
                  padding: EdgeInsets.fromLTRB(
                    ancho * 0.12,
                    ancho * 0.12,
                    ancho * 0.12,
                    enRapidas == null ? ancho * 0.32 : ancho * 0.44,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(sello.icono, size: ancho * 0.16, color: sello.color),
                      SizedBox(height: ancho * 0.04),
                      Text(
                        afinacion.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: ancho * 0.125,
                          color: activa ? scheme.onSurface : null,
                        ),
                      ),
                      SizedBox(height: ancho * 0.03),
                      _Notas(
                        cuerdas: afinacion.cuerdas,
                        referencia: referencia,
                        acento: sello.color,
                        tam: ancho * 0.095,
                      ),
                      if (afinacion.esMia) ...[
                        SizedBox(height: ancho * 0.04),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: ancho * 0.05,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: sello.color.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'mía',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: sello.color,
                              fontWeight: FontWeight.w700,
                              fontSize: ancho * 0.062,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (enRapidas != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: ancho * 0.05,
                  child: Center(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onEstrella,
                      child: Padding(
                        padding: EdgeInsets.all(ancho * 0.05),
                        child: Icon(
                          enRapidas!
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: ancho * 0.17,
                          color: enRapidas!
                              ? AppTheme.copper
                              : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Las seis notas en una línea, con las que cambian en color.
class _Notas extends StatelessWidget {
  const _Notas({
    required this.cuerdas,
    required this.referencia,
    required this.acento,
    required this.tam,
  });

  final List<int> cuerdas;
  final List<int> referencia;
  final Color acento;
  final double tam;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < cuerdas.length; i++) ...[
            if (i > 0) TextSpan(text: ' ', style: TextStyle(fontSize: tam)),
            TextSpan(
              text: nombreDeMidi(cuerdas[i]),
              style: TextStyle(
                fontSize: tam,
                height: 1.1,
                fontWeight: (i < referencia.length &&
                        cuerdas[i] != referencia[i])
                    ? FontWeight.w800
                    : FontWeight.w500,
                color: (i < referencia.length && cuerdas[i] != referencia[i])
                    ? acento
                    : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
      maxLines: 1,
      textAlign: TextAlign.center,
      overflow: TextOverflow.clip,
    );
  }
}

class _PintorPua extends CustomPainter {
  _PintorPua({required this.color, required this.activa});

  final Color color;
  final bool activa;

  /// La silueta: ancha de hombros arriba y punta redondeada abajo.
  static Path silueta(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.5, h * 0.03)
      ..cubicTo(w * 0.86, h * 0.03, w * 1.0, h * 0.17, w * 0.955, h * 0.40)
      ..cubicTo(w * 0.90, h * 0.70, w * 0.68, h * 0.97, w * 0.5, h * 0.97)
      ..cubicTo(w * 0.32, h * 0.97, w * 0.10, h * 0.70, w * 0.045, h * 0.40)
      ..cubicTo(w * 0.0, h * 0.17, w * 0.14, h * 0.03, w * 0.5, h * 0.03)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final pua = silueta(size);
    final rect = Offset.zero & size;

    if (activa) {
      // Halo: la elegida se separa del resto sin necesidad de un tic.
      canvas.drawPath(
        pua,
        Paint()
          ..color = color.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }

    canvas.drawPath(
      pua,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: activa ? 0.30 : 0.14),
            color.withValues(alpha: activa ? 0.10 : 0.04),
          ],
        ).createShader(rect),
    );
    canvas.drawPath(
      pua,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = activa ? 2.6 : 1.6
        ..color = color.withValues(alpha: activa ? 0.95 : 0.45),
    );
  }

  @override
  bool shouldRepaint(covariant _PintorPua old) =>
      old.color != color || old.activa != activa;
}
