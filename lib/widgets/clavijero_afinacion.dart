/// La vista previa de una afinación: la **cejuela con sus seis cuerdas**.
///
/// Antes cada afinación se resumía en seis cuadraditos con letras, todos
/// iguales. Funcionaba, pero no decía nada: ni qué cuerda es cuál, ni —lo más
/// importante— **en qué se diferencia de la estándar**, que es justo lo que
/// quieres saber al elegir un Drop D o un Open G.
///
/// Esta versión usa el lenguaje de la propia guitarra: una cejuela arriba, las
/// seis cuerdas colgando (la 6ª más gorda, como en la realidad) y, debajo de
/// cada una, su nota. Las cuerdas que **cambian** respecto a la referencia se
/// pintan con el color de acento y llevan su diferencia en semitonos (−2, +1),
/// así que de un vistazo ves que un Drop D solo toca la cuerda más grave.
library;

import 'package:flutter/material.dart';

import '../models/afinacion.dart';

class ClavijeroAfinacion extends StatelessWidget {
  const ClavijeroAfinacion({
    super.key,
    required this.cuerdas,
    this.referencia = const [40, 45, 50, 55, 59, 64],
    this.resaltado = false,
    this.compacto = false,
  });

  /// Notas MIDI objetivo, de la 6ª (más grave) a la 1ª.
  final List<int> cuerdas;

  /// Con qué se compara para marcar lo que cambia. Por defecto, la estándar.
  final List<int> referencia;

  /// Si la afinación está elegida ahora mismo (sube el contraste).
  final bool resaltado;

  /// Versión apretada, para listas largas.
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final acento = scheme.primary;
    final hueso = resaltado
        ? acento.withValues(alpha: 0.9)
        : scheme.onSurfaceVariant.withValues(alpha: 0.55);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // La cejuela: la barra de hueso de la que cuelgan las cuerdas.
        Container(
          height: 4,
          decoration: BoxDecoration(
            color: hueso,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Row(
          children: [
            for (var i = 0; i < cuerdas.length; i++)
              Expanded(
                child: _Cuerda(
                  nota: nombreDeMidi(cuerdas[i]),
                  // La 6ª es la más gorda y la 1ª la más fina, como se ven.
                  grosor: 2.6 - 1.5 * i / (cuerdas.length - 1),
                  delta: i < referencia.length
                      ? cuerdas[i] - referencia[i]
                      : 0,
                  resaltado: resaltado,
                  compacto: compacto,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Cuerda extends StatelessWidget {
  const _Cuerda({
    required this.nota,
    required this.grosor,
    required this.delta,
    required this.resaltado,
    required this.compacto,
  });

  final String nota;
  final double grosor;
  final int delta;
  final bool resaltado;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cambia = delta != 0;
    final acento = scheme.primary;
    final color = cambia
        ? acento
        : (resaltado ? scheme.onSurface : scheme.onSurfaceVariant);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // La cuerda colgando de la cejuela.
        Container(
          width: grosor,
          height: compacto ? 10 : 14,
          color: cambia ? acento : color.withValues(alpha: 0.4),
        ),
        SizedBox(height: compacto ? 3 : 5),
        Text(
          nota,
          maxLines: 1,
          style: (compacto
                  ? theme.textTheme.labelSmall
                  : theme.textTheme.labelMedium)
              ?.copyWith(
            color: color,
            fontWeight: cambia ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
        // La diferencia con la referencia, solo donde la hay.
        if (cambia)
          Text(
            delta > 0 ? '+$delta' : '$delta',
            maxLines: 1,
            style: theme.textTheme.labelSmall?.copyWith(
              color: acento,
              fontWeight: FontWeight.w700,
              fontSize: 10,
              height: 1.1,
            ),
          ),
      ],
    );
  }
}
