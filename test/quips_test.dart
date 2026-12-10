import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/models/quips.dart';

void main() {
  test('cada situación tiene frases de sobra', () {
    for (final situation in QuipSituation.values) {
      final phrases = QuipBook.bank[situation];
      expect(phrases, isNotNull, reason: 'falta ${situation.name}');
      expect(phrases!.length, greaterThanOrEqualTo(4),
          reason: '${situation.name} tiene pocas frases');
    }
  });

  test('rellena los huecos {n} y {acorde}', () {
    final book = QuipBook(random: Random(1));
    for (var i = 0; i < 6; i++) {
      expect(book.pick(QuipSituation.racha, n: 7).text, isNot(contains('{n}')));
      expect(book.pick(QuipSituation.hito, n: 25).text, isNot(contains('{n}')));
      expect(book.pick(QuipSituation.repetido, chord: 'Cmaj7').text,
          isNot(contains('{acorde}')));
    }
  });

  test('no repite frases mientras le queden sin decir', () {
    final book = QuipBook(random: Random(3));
    final options = QuipBook.bank[QuipSituation.rapido]!.length;
    final dichas = <String>{};
    for (var i = 0; i < options; i++) {
      final text = book.pick(QuipSituation.rapido).text;
      expect(dichas.add(text), isTrue, reason: 'repitió "$text"');
    }
  });

  test('agotado el repertorio, sigue dando frases', () {
    final book = QuipBook(random: Random(5));
    for (var i = 0; i < 40; i++) {
      expect(book.pick(QuipSituation.abierto).text, isNotEmpty);
    }
  });

  test('el tono acompaña a la situación', () {
    expect(QuipSituation.relampago.mood, QuipMood.celebra);
    expect(QuipSituation.racha.mood, QuipMood.celebra);
    expect(QuipSituation.agotado.mood, QuipMood.pica);
    expect(QuipSituation.rachaRota.mood, QuipMood.pica);
    expect(QuipSituation.raro.mood, QuipMood.info);
  });

  test('las frases con hueco {n} solo están donde se rellena', () {
    const conNumero = {QuipSituation.racha, QuipSituation.hito};
    for (final entry in QuipBook.bank.entries) {
      if (conNumero.contains(entry.key)) continue;
      for (final phrase in entry.value) {
        expect(phrase, isNot(contains('{n}')),
            reason: '${entry.key.name}: "$phrase"');
      }
    }
  });
}
