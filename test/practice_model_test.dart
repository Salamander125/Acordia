import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/models/chord.dart';
import 'package:acordia/services/chord_library.dart';
import 'package:acordia/services/chord_service.dart';

void main() {
  group('Categorías de acordes', () {
    test('cada calidad del catálogo está en exactamente una categoría', () {
      for (final q in ChordQualities.all) {
        final cats = ChordCategory.values
            .where((c) => ChordCategoryInfo.qualityIds[c]!.contains(q.id))
            .toList();
        expect(cats, hasLength(1),
            reason: 'la calidad "${q.id}" está en categorías $cats');
      }
    });

    test('todos los ids de las categorías existen en el catálogo', () {
      for (final ids in ChordCategoryInfo.qualityIds.values) {
        for (final id in ids) {
          expect(ChordQualities.byId(id), isNotNull, reason: 'id "$id"');
        }
      }
    });

    test('las categorías por defecto son esenciales y séptimas', () {
      expect(ChordCategoryInfo.defaults,
          {ChordCategory.esenciales, ChordCategory.septimas});
    });
  });

  group('ChordService.practiceChords (assets reales)', () {
    late ChordService service;

    setUpAll(() {
      final g = File('assets/chords/guitar.json').readAsStringSync();
      final p = File('assets/chords/piano.json').readAsStringSync();
      service = ChordService(ChordLibrary.parse(guitarJson: g, pianoJson: p));
    });

    test('filtrar por una categoría solo devuelve acordes de esa categoría',
        () {
      final chords = service.practiceChords(
        categories: {ChordCategory.esenciales},
        guitar: true,
      );
      expect(chords, isNotEmpty);
      for (final c in chords) {
        expect(ChordCategoryInfo.categoryOf(c.quality.id),
            ChordCategory.esenciales);
      }
    });

    test('añadir categorías aumenta el número de acordes', () {
      final soloEsenciales = service
          .practiceChords(categories: {ChordCategory.esenciales}, guitar: true)
          .length;
      final conDefaults = service
          .practiceChords(categories: ChordCategoryInfo.defaults, guitar: true)
          .length;
      expect(conDefaults, greaterThan(soloEsenciales));
    });

    test('onlyBarre devuelve únicamente acordes con alguna cejilla', () {
      final todos = service
          .practiceChords(categories: ChordCategoryInfo.defaults, guitar: true)
          .length;
      final conCejilla = service.practiceChords(
        categories: ChordCategoryInfo.defaults,
        guitar: true,
        onlyBarre: true,
      );
      expect(conCejilla, isNotEmpty);
      expect(conCejilla.length, lessThanOrEqualTo(todos));
      for (final c in conCejilla) {
        expect(service.resolve(c).guitarVoicings.any((v) => v.hasBarre), isTrue,
            reason: '${c.name} debería tener una posición con cejilla');
      }
    });

    test('piano devuelve acordes con posiciones de piano', () {
      final chords = service.practiceChords(
        categories: {ChordCategory.esenciales},
        guitar: false,
      );
      expect(chords, isNotEmpty);
      for (final c in chords) {
        expect(service.resolve(c).pianoVoicings, isNotEmpty);
      }
    });
  });
}
