import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/models/practice.dart';
import 'package:acordia/screens/chord_practice_screen.dart';
import 'package:acordia/screens/chords_setup_screen.dart';
import 'package:acordia/screens/home_screen.dart';
import 'package:acordia/services/chord_library.dart';
import 'package:acordia/services/chord_service.dart';
import 'package:acordia/theme/app_theme.dart';

/// Tamaños de pantalla reales de móvil, en píxeles lógicos.
///
/// 360×640 no es un capricho: es el suelo de los Android que todavía se venden,
/// y si algo se desborda, se desborda ahí.
const Size _movilPequeno = Size(360, 640);
const Size _movilNormal = Size(390, 844);

/// 320 px es el suelo histórico de Android, y además es más estrecho que
/// cualquier ventana que alguien arrastre en el escritorio. Si entra aquí,
/// entra en todas partes.
const Size _estrechoExtremo = Size(320, 640);

ChordService _diskService() {
  final g = File('assets/chords/guitar.json').readAsStringSync();
  final p = File('assets/chords/piano.json').readAsStringSync();
  return ChordService(ChordLibrary.parse(guitarJson: g, pianoJson: p));
}

Widget _app(Widget home) =>
    MaterialApp(theme: AppTheme.dark(), home: home);

void main() {
  late ChordService service;
  setUpAll(() => service = _diskService());

  /// Pone el lienzo del test al tamaño de un móvil y lo deja como estaba al
  /// terminar. Sin esto, todo se prueba en una ventana de escritorio de 800×600
  /// y los desbordes de móvil no aparecen nunca.
  void usarMovil(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Deja pasar una transición. No se puede usar `pumpAndSettle`: el fondo de
  /// la app tiene una animación que no para nunca.
  Future<void> dejarPasar(WidgetTester tester,
      [Duration d = const Duration(milliseconds: 400)]) async {
    await tester.pump();
    await tester.pump(d);
  }

  // ---------------------------------------------------------------------------
  // Que quepa
  // ---------------------------------------------------------------------------
  // Un desborde en Flutter revienta el test por su cuenta, así que basta con
  // recorrer las pantallas al tamaño correcto para que quede demostrado.

  for (final size in [_estrechoExtremo, _movilPequeno, _movilNormal]) {
    final nombre = '${size.width.toInt()}×${size.height.toInt()}';

    testWidgets('la configuración entra completa en $nombre', (tester) async {
      usarMovil(tester, size);
      await tester.pumpWidget(_app(ChordsSetupScreen(service: service)));
      await dejarPasar(tester);

      expect(find.text('¿Con qué vas a tocar?'), findsOneWidget);
      await tester.tap(find.text('Guitarra'));
      await dejarPasar(tester);

      expect(find.text('Elige tu modo'), findsOneWidget);
      await tester.ensureVisible(find.text('Contrarreloj'));
      await tester.pump();
      await tester.tap(find.text('Contrarreloj'));
      await dejarPasar(tester);
      // Tocar el modo despliega su ficha; desde ahí se confirma.
      await tester.tap(find.text('Elegir este modo'));
      await dejarPasar(tester);

      expect(find.text('¿Con qué acordes?'), findsOneWidget);
      await tester.ensureVisible(find.text('Empezar'));
      await tester.pump();
    });

    testWidgets('los cuatro instrumentos se ven sin scroll en $nombre',
        (tester) async {
      usarMovil(tester, size);
      await tester.pumpWidget(_app(ChordsSetupScreen(service: service)));
      await dejarPasar(tester);

      // Sin tocar ni desplazar nada: los cuatro principales están a la vista.
      for (final nombre in ['Guitarra', 'Bajo', 'Piano', 'Batería']) {
        expect(find.text(nombre), findsOneWidget, reason: 'falta $nombre');
      }
      // Bajo y batería todavía no se pueden elegir: salen marcados.
      expect(find.text('Pronto'), findsNWidgets(2));
    });

    testWidgets('el inicio entra completo en $nombre', (tester) async {
      usarMovil(tester, size);
      await tester.pumpWidget(
        _app(HomeScreen(onOpenSection: (_) {})),
      );
      await dejarPasar(tester);
      expect(find.text('¿Qué practicamos hoy?'), findsOneWidget);
    });

    testWidgets('la práctica entra completa en $nombre', (tester) async {
      usarMovil(tester, size);
      await tester.pumpWidget(_app(ChordPracticeScreen(
        service: service,
        settings: const PracticeSettings(mode: PracticeMode.contrarreloj),
      )));
      await dejarPasar(tester);
      expect(find.text('Lo tengo'), findsOneWidget);
    });
  }

  // ---------------------------------------------------------------------------
  // Color por instrumento
  // ---------------------------------------------------------------------------

  group('color por instrumento', () {
    test('cada instrumento tiene un color distinto', () {
      final bases = AppTheme.skins.values.map((s) => s.base).toSet();
      expect(bases.length, AppTheme.skins.length,
          reason: 'dos instrumentos comparten color');
    });

    test('el verde agua queda libre para la voz y las herramientas', () {
      for (final skin in AppTheme.skins.values) {
        expect(skin.base, isNot(AppTheme.teal));
      }
    });

    test('la guitarra se queda el ámbar de la marca', () {
      expect(AppTheme.guitarSkin.base, AppTheme.amber);
      expect(AppTheme.skinOf(PracticeInstrument.guitarra), AppTheme.guitarSkin);
    });

    test('el piano es azul y la batería naranja', () {
      // Azul: el canal azul manda sobre el rojo.
      expect(AppTheme.pianoSkin.base.b, greaterThan(AppTheme.pianoSkin.base.r));
      expect(AppTheme.skinOf(PracticeInstrument.piano), AppTheme.pianoSkin);
      // Naranja: al contrario, y es el cobre que ya existía.
      expect(AppTheme.drumsSkin.base.r, greaterThan(AppTheme.drumsSkin.base.b));
      expect(AppTheme.drumsSkin.base, AppTheme.copper);
    });

    test('lo que se escribe encima del color se lee', () {
      // La norma pide 4.5:1 para texto normal. Una heurística de "claro sobre
      // oscuro" no basta: el violeta y el azul la pasaban y daban 3.6:1.
      AppTheme.skins.forEach((nombre, skin) {
        expect(_contraste(skin.onBase, skin.base), greaterThanOrEqualTo(4.5),
            reason: 'el texto sobre el color de $nombre no llega a 4.5:1');
      });
    });

    test('el color se distingue del fondo de la app', () {
      // 3:1 es lo que pide la norma para bordes, iconos y controles.
      final surface = AppTheme.dark().colorScheme.surface;
      AppTheme.skins.forEach((nombre, skin) {
        expect(_contraste(skin.base, surface), greaterThanOrEqualTo(3.0),
            reason: 'el color de $nombre se pierde sobre la madera del fondo');
      });
    });

    test('el degradado va de claro a oscuro, sin saltos', () {
      for (final skin in AppTheme.skins.values) {
        expect(skin.gradient.length, greaterThanOrEqualTo(2));
        expect(skin.gradient, contains(skin.base));
      }
    });

    test('el tinte se queda cerca de la superficie, no la tapa', () {
      final scheme = AppTheme.dark().colorScheme;
      final tinte = AppTheme.pianoSkin.tint(scheme);
      // Un tinte del 12 % tiene que parecerse mucho más a la madera del tema
      // que al azul del piano: es un fondo, no un color plano.
      double dist(Color a, Color b) =>
          ((a.r - b.r).abs() + (a.g - b.g).abs() + (a.b - b.b).abs());
      expect(dist(tinte, scheme.surface),
          lessThan(dist(tinte, AppTheme.pianoSkin.base)));
    });

    test('el canto es más oscuro que el color', () {
      final skin = AppTheme.guitarSkin;
      expect(skin.edge().computeLuminance(),
          lessThan(skin.base.computeLuminance()));
    });
  });
}

/// Contraste entre dos colores según la norma (WCAG): de 1:1 (iguales) a 21:1
/// (negro contra blanco). [Color.computeLuminance] ya devuelve la luminancia
/// relativa que pide la fórmula.
double _contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}
