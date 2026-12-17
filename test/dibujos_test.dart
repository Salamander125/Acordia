/// Lo que se dibuja a mano no se puede comprobar "a ojo" desde un test, pero sí
/// se puede exigir que **no reviente** a ningún tamaño y que la información que
/// lleva encima sea la correcta. Lo bonito lo juzga el ojo; esto cubre el resto.
library;

import 'package:acordia/models/afinacion.dart';
import 'package:acordia/theme/app_theme.dart';
import 'package:acordia/widgets/pua_afinacion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _marco(Widget hijo) => MaterialApp(
      theme: AppTheme.dark(),
      home: Scaffold(body: Center(child: hijo)),
    );

void main() {
  group('púa de afinación', () {
    const drop = Afinacion('Drop D', [38, 45, 50, 55, 59, 64],
        familia: 'Drop');

    testWidgets('enseña el nombre y las seis notas', (tester) async {
      await tester.pumpWidget(
        _marco(const PuaAfinacion(afinacion: drop, activa: false)),
      );
      expect(find.text('Drop D'), findsOneWidget);
      final texto = tester.widgetList<Text>(find.byType(Text));
      final todo = texto.map((t) => t.textSpan?.toPlainText() ?? '').join(' ');
      for (final nota in ['D', 'A', 'G', 'B', 'E']) {
        expect(todo.contains(nota), isTrue, reason: 'falta $nota');
      }
    });

    testWidgets('marca en color solo la cuerda que cambia', (tester) async {
      await tester.pumpWidget(
        _marco(const PuaAfinacion(afinacion: drop, activa: false)),
      );
      final acento = selloFamilia(drop).color;
      // En un Drop D solo baja la sexta: una nota marcada, ni más ni menos.
      final marcadas = tester
          .widgetList<Text>(find.byType(Text))
          .expand((t) => (t.textSpan as TextSpan?)?.children ?? const [])
          .whereType<TextSpan>()
          .where((s) => s.style?.color == acento && (s.text ?? '').trim().isNotEmpty)
          .length;
      expect(marcadas, 1);
    });

    testWidgets('la estándar no marca ninguna', (tester) async {
      await tester.pumpWidget(_marco(
        const PuaAfinacion(
          afinacion: Afinacion('Estándar', [40, 45, 50, 55, 59, 64],
              familia: 'Estándar'),
          activa: true,
        ),
      ));
      final acento = selloFamilia(
        const Afinacion('Estándar', [40, 45, 50, 55, 59, 64],
            familia: 'Estándar'),
      ).color;
      final marcadas = tester
          .widgetList<Text>(find.byType(Text))
          .expand((t) => (t.textSpan as TextSpan?)?.children ?? const [])
          .whereType<TextSpan>()
          .where((s) => s.style?.color == acento && (s.text ?? '').trim().isNotEmpty)
          .length;
      expect(marcadas, 0);
    });

    testWidgets('cada familia tiene su color, sin repetirse', (tester) async {
      final colores = <Color>{};
      for (final f in ['Estándar', 'Drop', 'Abiertas', 'Modales']) {
        colores.add(
          selloFamilia(Afinacion('x', const [40, 45, 50, 55, 59, 64],
                  familia: f))
              .color,
        );
      }
      expect(colores.length, 4);
    });
  });
}
