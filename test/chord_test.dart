import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/models/chord.dart';

void main() {
  group('pitchClassOf', () {
    test('notas naturales', () {
      expect(pitchClassOf('C'), 0);
      expect(pitchClassOf('E'), 4);
      expect(pitchClassOf('G'), 7);
      expect(pitchClassOf('B'), 11);
    });

    test('enarmónicos equivalentes', () {
      expect(pitchClassOf('Db'), pitchClassOf('C#'));
      expect(pitchClassOf('D#'), pitchClassOf('Eb'));
      expect(pitchClassOf('Gb'), pitchClassOf('F#'));
      expect(pitchClassOf('A#'), pitchClassOf('Bb'));
    });

    test('casos límite teóricos', () {
      expect(pitchClassOf('B#'), 0);
      expect(pitchClassOf('Cb'), 11);
      expect(pitchClassOf('E#'), 5);
      expect(pitchClassOf('Fb'), 4);
    });

    test('tolera espacios y minúsculas', () {
      expect(pitchClassOf(' bb '), 10);
      expect(pitchClassOf('f#'), 6);
    });

    test('devuelve null si no se reconoce', () {
      expect(pitchClassOf('H'), isNull);
      expect(pitchClassOf(''), isNull);
      expect(pitchClassOf('xyz'), isNull);
    });
  });

  group('Chord: notas por fórmula', () {
    test('C mayor = C E G', () {
      final c = Chord.named('C', 'major');
      expect(c.notePitchClasses, [0, 4, 7]);
      expect(c.noteNames, ['C', 'E', 'G']);
      expect(c.name, 'C');
      expect(c.rootName, 'C');
    });

    test('A menor = A C E', () {
      final c = Chord.named('A', 'minor');
      expect(c.noteNames, ['A', 'C', 'E']);
      expect(c.name, 'Am');
    });

    test('G7 (dominante) = G B D F', () {
      final c = Chord.named('G', 'dom7');
      expect(c.noteNames, ['G', 'B', 'D', 'F']);
      expect(c.name, 'G7');
    });

    test('F#m7b5 = F# A C E', () {
      final c = Chord.named('F#', 'm7b5');
      expect(c.noteNames, ['F#', 'A', 'C', 'E']);
      expect(c.name, 'F#m7b5');
    });

    test('Bb maj7 = Bb D F A', () {
      final c = Chord.named('Bb', 'maj7');
      expect(c.noteNames, ['Bb', 'D', 'F', 'A']);
      expect(c.name, 'Bbmaj7');
    });

    test('C5 (power chord) = C G', () {
      final c = Chord.named('C', 'power');
      expect(c.noteNames, ['C', 'G']);
      expect(c.name, 'C5');
    });

    test('add9 incluye la novena (D) sin duplicar octava', () {
      final c = Chord.named('C', 'add9');
      // intervalos [0,4,7,14] -> clases [0,4,7,2]
      expect(c.notePitchClasses, [0, 4, 7, 2]);
      expect(c.noteNames, ['C', 'E', 'G', 'D']);
    });

    test('fullLabel describe tónica y calidad', () {
      expect(Chord.named('A', 'minor').fullLabel, 'A menor');
      expect(Chord.named('G', 'dom7').fullLabel, 'G séptima (dominante)');
    });

    test('nombres con tónica alterada usan la grafía canónica', () {
      // Db se normaliza a C# (grafía de chords-db).
      expect(Chord.named('Db', 'major').rootName, 'C#');
      expect(Chord.named('Db', 'major').name, 'C#');
    });

    test('lanza ArgumentError con entradas inválidas', () {
      expect(() => Chord.named('H', 'major'), throwsArgumentError);
      expect(() => Chord.named('C', 'noexiste'), throwsArgumentError);
    });

    test('igualdad por tónica y calidad', () {
      expect(Chord.named('C', 'major'), Chord.named('C', 'major'));
      expect(Chord.named('C', 'major'), isNot(Chord.named('C', 'minor')));
      expect(Chord.named('C', 'major'), isNot(Chord.named('D', 'major')));
    });
  });

  group('catálogo de calidades', () {
    test('todas las calidades tienen sufijo para guitarra y piano', () {
      for (final q in ChordQualities.all) {
        expect(q.guitarSuffix, isNotNull, reason: 'guitarra: ${q.id}');
        expect(q.pianoSuffix, isNotNull, reason: 'piano: ${q.id}');
        expect(q.intervals.first, 0, reason: 'intervalo raíz: ${q.id}');
      }
    });

    test('búsqueda por id y por símbolo', () {
      expect(ChordQualities.byId('dom7')?.symbol, '7');
      expect(ChordQualities.bySymbol('m')?.id, 'minor');
      expect(ChordQualities.byId('noexiste'), isNull);
    });
  });
}
