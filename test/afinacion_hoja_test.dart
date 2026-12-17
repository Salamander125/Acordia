/// La hoja de afinación tiene que **caber de una vez**.
///
/// Que exista un `SingleChildScrollView` de red de seguridad no vale como
/// excusa: si para llegar al botón de confirmar hay que bajar rodando, la
/// pantalla está mal hecha. Aquí se mide de verdad, en un móvil normal y en el
/// suelo de 360×640.
library;

import 'package:acordia/screens/tuner_screen.dart';
import 'package:acordia/theme/app_theme.dart';
import 'package:acordia/widgets/pua_afinacion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Sin esto el repositorio no carga y la hoja sale sin ninguna púa: se
  // estaría midiendo una pantalla vacía.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> abrirHoja(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark(), home: const TunerScreen()),
    );
    await tester.pump();
    // Deja que el repositorio termine de cargar antes de abrir la hoja.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byType(AppBar).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('cabe entera en un móvil normal, sin bajar a buscar el botón',
      (tester) async {
    await abrirHoja(tester, const Size(390, 844));

    final confirmar = find.text('Usar esta afinación');
    expect(confirmar, findsOneWidget);
    // Si hiciera falta scroll, el botón caería por debajo del borde.
    expect(tester.getRect(confirmar).bottom, lessThanOrEqualTo(844));
  });

  testWidgets('también en el suelo de 360×640', (tester) async {
    await abrirHoja(tester, const Size(360, 640));
    expect(tester.getRect(find.text('Usar esta afinación')).bottom,
        lessThanOrEqualTo(640));
  });

  testWidgets('la biblioteca busca y filtra', (tester) async {
    await abrirHoja(tester, const Size(390, 844));

    await tester.tap(find.byTooltip('Biblioteca'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Biblioteca'), findsWidgets);

    // Buscar por nombre deja fuera a las demás.
    await tester.enterText(find.byType(TextField), 'drop');
    await tester.pump();
    expect(find.widgetWithText(PuaAfinacion, 'Drop D'), findsOneWidget);
    expect(find.widgetWithText(PuaAfinacion, 'Estándar'), findsNothing);

    // Y una búsqueda sin resultados lo dice, en vez de dejar un hueco.
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    expect(find.text('Nada con eso.'), findsOneWidget);
  });

  testWidgets('el filtro por familia se puede quitar tocándolo otra vez',
      (tester) async {
    await abrirHoja(tester, const Size(390, 844));
    await tester.tap(find.byTooltip('Biblioteca'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.widgetWithText(FilterChip, 'Drop'));
    await tester.pump();
    expect(find.widgetWithText(PuaAfinacion, 'Estándar'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, 'Drop'));
    await tester.pump();
    expect(find.widgetWithText(PuaAfinacion, 'Estándar'), findsOneWidget);
  });

  testWidgets('la hoja mide lo mismo en todas sus vistas', (tester) async {
    await abrirHoja(tester, const Size(390, 844));

    // El botón de acción va anclado abajo: si la hoja cambiara de alto al
    // cambiar de vista, el botón saltaría de sitio.
    final enRapidas = tester.getRect(find.text('Usar esta afinación')).bottom;

    await tester.tap(find.byTooltip('Biblioteca'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final enBiblioteca = tester.getRect(find.text('Crear afinación')).bottom;

    expect((enRapidas - enBiblioteca).abs(), lessThan(1.0));
  });

  testWidgets('las filas de púas quedan centradas', (tester) async {
    await abrirHoja(tester, const Size(390, 844));

    final cajas = tester
        .widgetList<PuaAfinacion>(find.byType(PuaAfinacion))
        .toList();
    expect(cajas.length, greaterThan(3), reason: 'hacen falta dos filas');

    // Agrupa por fila (mismo borde superior) y comprueba que el centro de
    // cada una cae en el centro de la pantalla. Una fila incompleta pegada a
    // la izquierda es justo lo que hace que el bloque se vea torcido.
    final porFila = <double, List<Rect>>{};
    for (var i = 0; i < cajas.length; i++) {
      final r = tester.getRect(find.byType(PuaAfinacion).at(i));
      porFila.putIfAbsent(r.top.roundToDouble(), () => []).add(r);
    }
    expect(porFila.length, greaterThan(1), reason: 'hacen falta dos filas');

    for (final fila in porFila.values) {
      final izq = fila.map((r) => r.left).reduce((a, b) => a < b ? a : b);
      final der = fila.map((r) => r.right).reduce((a, b) => a > b ? a : b);
      expect((izq + der) / 2, closeTo(390 / 2, 1.5));
    }
  });
}
