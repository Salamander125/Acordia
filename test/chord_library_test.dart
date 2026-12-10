import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/models/chord.dart';
import 'package:acordia/services/chord_library.dart';
import 'package:acordia/services/chord_service.dart';

/// JSON de guitarra de muestra, con el mismo formato que chords-db pero con
/// solo unos pocos acordes, para probar el parseo sin depender del asset real.
final String _guitarSample = jsonEncode({
  'main': {'strings': 6, 'fretsOnChord': 4, 'name': 'guitar'},
  'keys': ['C', 'A', 'F'],
  'suffixes': ['major', 'minor', 'm7'],
  'chords': {
    'C': [
      {
        'key': 'C',
        'suffix': 'major',
        'positions': [
          {
            'frets': [-1, 3, 2, 0, 1, 0],
            'fingers': [0, 3, 2, 0, 1, 0],
            'baseFret': 1,
            'barres': <int>[],
            'midi': [48, 52, 55, 60, 64],
          },
        ],
      },
    ],
    'A': [
      {
        'key': 'A',
        'suffix': 'minor',
        'positions': [
          {
            'frets': [-1, 0, 2, 2, 1, 0],
            'fingers': [0, 0, 2, 3, 1, 0],
            'baseFret': 1,
            'barres': <int>[],
            'midi': [45, 52, 57, 60, 64],
          },
        ],
      },
    ],
    'F': [
      {
        'key': 'F',
        'suffix': 'major',
        'positions': [
          {
            'frets': [1, 3, 3, 2, 1, 1],
            'fingers': [1, 3, 4, 2, 1, 1],
            'baseFret': 1,
            'barres': [1],
            'capo': true,
            'midi': [41, 48, 53, 57, 60, 65],
          },
        ],
      },
    ],
  },
});

/// JSON de piano de muestra (ojo: menor es sufijo "m", no "minor").
final String _pianoSample = jsonEncode({
  'main': {'name': 'piano', 'keys': 88},
  'keys': ['C'],
  'suffixes': ['major', 'm'],
  'chords': {
    'C': [
      {
        'key': 'C',
        'suffix': 'major',
        'positions': [
          {
            'frets': ['C', 'E', 'G'],
            'fingers': ['1', '3', '5'],
            'midi': [60, 64, 67],
          },
        ],
      },
      {
        'key': 'C',
        'suffix': 'm',
        'positions': [
          {
            'frets': ['C', 'Eb', 'G'],
            'fingers': ['1', 'b3', '5'],
            'midi': [60, 63, 67],
          },
        ],
      },
    ],
  },
});

void main() {
  group('ChordLibrary.parse', () {
    late ChordLibrary lib;

    setUp(() {
      lib = ChordLibrary.parse(
        guitarJson: _guitarSample,
        pianoJson: _pianoSample,
      );
    });

    test('devuelve la posición de guitarra de C mayor', () {
      final voicings = lib.guitarVoicings(Chord.named('C', 'major'));
      expect(voicings, hasLength(1));
      expect(voicings.first.frets, [-1, 3, 2, 0, 1, 0]);
      expect(voicings.first.fingers, [0, 3, 2, 0, 1, 0]);
      expect(voicings.first.hasBarre, isFalse);
    });

    test('mapea el sufijo "minor" de guitarra (A menor)', () {
      final voicings = lib.guitarVoicings(Chord.named('A', 'minor'));
      expect(voicings, hasLength(1));
      expect(voicings.first.frets, [-1, 0, 2, 2, 1, 0]);
    });

    test('detecta la cejilla en el F mayor', () {
      final voicings = lib.guitarVoicings(Chord.named('F', 'major'));
      expect(voicings, hasLength(1));
      expect(voicings.first.hasBarre, isTrue);
      expect(voicings.first.barres, [1]);
      expect(voicings.first.capo, isTrue);
    });

    test('mapea el sufijo "m" de piano (C menor), distinto al de guitarra', () {
      final voicings = lib.pianoVoicings(Chord.named('C', 'minor'));
      expect(voicings, hasLength(1));
      expect(voicings.first.keys, ['C', 'Eb', 'G']);
      expect(voicings.first.fingers, ['1', 'b3', '5']);
    });

    test('C mayor en piano', () {
      final voicings = lib.pianoVoicings(Chord.named('C', 'major'));
      expect(voicings.single.keys, ['C', 'E', 'G']);
    });

    test('acorde ausente devuelve lista vacía', () {
      expect(lib.guitarVoicings(Chord.named('E', 'dim7')), isEmpty);
      expect(lib.pianoVoicings(Chord.named('G', 'maj7')), isEmpty);
    });

    test('hasVoicings refleja la disponibilidad', () {
      expect(lib.hasVoicings(Chord.named('C', 'major')), isTrue);
      expect(lib.hasVoicings(Chord.named('E', 'dim7')), isFalse);
    });
  });

  group('ChordService con biblioteca de muestra', () {
    late ChordService service;

    setUp(() {
      service = ChordService(
        ChordLibrary.parse(guitarJson: _guitarSample, pianoJson: _pianoSample),
      );
    });

    test('resolve devuelve notas y digitaciones juntas', () {
      final resolved = service.resolveNamed('C', 'major');
      expect(resolved.noteNames, ['C', 'E', 'G']);
      expect(resolved.hasGuitarVoicings, isTrue);
      expect(resolved.hasPianoVoicings, isTrue);
    });

    test('availableChords lista solo acordes con digitación', () {
      final chords = service.availableChords();
      expect(chords, contains(Chord.named('C', 'major')));
      expect(chords, contains(Chord.named('A', 'minor')));
      // No está en la muestra:
      expect(chords, isNot(contains(Chord.named('E', 'dim7'))));
    });
  });

  group('Integración con los assets reales de chords-db', () {
    // Lee los JSON descargados directamente de disco (los mismos archivos que
    // la app carga como assets) y comprueba que se parsean y consultan de
    // verdad. No usa rootBundle, que no sirve assets de forma fiable en tests.
    late ChordService service;

    setUpAll(() {
      final guitarJson = File('assets/chords/guitar.json').readAsStringSync();
      final pianoJson = File('assets/chords/piano.json').readAsStringSync();
      service = ChordService(
        ChordLibrary.parse(guitarJson: guitarJson, pianoJson: pianoJson),
      );
    });

    test('C mayor existe con notas y digitaciones reales', () {
      final cMajor = service.resolveNamed('C', 'major');
      expect(cMajor.noteNames, ['C', 'E', 'G']);
      expect(cMajor.hasGuitarVoicings, isTrue);
      expect(cMajor.hasPianoVoicings, isTrue);
    });

    test('el F mayor real tiene alguna posición con cejilla', () {
      final fMajor = service.resolveNamed('F', 'major');
      expect(fMajor.hasGuitarVoicings, isTrue);
      expect(
        fMajor.guitarVoicings.any((v) => v.hasBarre),
        isTrue,
        reason: 'el F mayor debería tener alguna posición con cejilla',
      );
    });

    test('availableChords encuentra muchos acordes reales', () {
      expect(service.availableChords().length, greaterThan(100));
    });
  });
}
