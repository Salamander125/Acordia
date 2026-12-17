import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:acordia/theme/app_theme.dart';
import 'package:acordia/widgets/mascota_nivel.dart';

void main() {
  testWidgets('las seis mascotas se pintan y ocupan lo que se les pide',
      (tester) async {
    for (var nivel = 1; nivel <= mascotasNivel; nivel++) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Center(child: MascotaNivel(nivel: nivel, size: 58)),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull, reason: 'falla el nivel $nivel');
      expect(tester.getSize(find.byType(MascotaNivel)), const Size(58, 58));
    }
  });

  testWidgets('un nivel fuera de rango no revienta', (tester) async {
    for (final nivel in [0, -3, 99]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Center(child: MascotaNivel(nivel: nivel)),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'falla con $nivel');
    }
  });
}
