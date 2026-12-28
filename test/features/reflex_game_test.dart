import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:simple_chinese/data/models/word.dart';
import 'package:simple_chinese/features/reflex/reflex_game.dart';

void main() {
  final words = [
    for (var i = 0; i < 12; i++)
      Word(
        id: 'w$i', hanzi: '字$i', pinyin: 'zi $i', hanViet: '', meaningVi: 'nghĩa $i',
        level: 1, lessonId: 'l1', mustWrite: false),
  ];
  ReflexGame newGame({Map<String, double> weights = const {}, ReflexMode mode = ReflexMode.read}) =>
      ReflexGame(words: words, mode: mode, weights: weights, random: Random(5));
  const step = Duration(milliseconds: 50);

  test('mỗi câu có 4 nghĩa khác nhau và chứa đáp án', () {
    final game = newGame();
    for (var i = 0; i < 30 && game.phase != ReflexPhase.finished; i++) {
      final q = game.question;
      expect({for (final w in q.options) w.meaningVi}, hasLength(4));
      expect(q.options.where((w) => w.id == q.word.id), hasLength(1));
      game.answer(q.word);
      game.tick(const Duration(milliseconds: 300));
      expect(game.question.word.id, isNot(q.word.id));
    }
  });

  test('đúng liên tiếp: điểm thưởng tăng, thời gian mỗi câu giảm tới mức sàn', () {
    final game = newGame();
    final gains = <int>[];
    final limits = <Duration>[game.questionLimit];
    for (var i = 0; i < 15; i++) {
      final before = game.score;
      expect(game.answer(game.question.word), isTrue);
      gains.add(game.score - before);
      limits.add(game.questionLimit);
      game.tick(const Duration(milliseconds: 300));
    }
    expect(gains.first, 10);
    expect(gains.last, 30);
    expect(limits.first, const Duration(seconds: 6));
    expect(limits.last, const Duration(milliseconds: 2500));
    expect(game.bestCombo, 15);
  });

  test('sai: mất chuỗi, ghi vào danh sách cần ôn, bấm lần hai không tính', () {
    final game = newGame();
    game.answer(game.question.word);
    game.tick(const Duration(milliseconds: 300));
    final q = game.question;
    final wrong = q.options.firstWhere((w) => w.id != q.word.id);
    expect(game.answer(wrong), isFalse);
    expect(game.answer(q.word), isNull);
    expect(game.combo, 0);
    expect(game.missed.keys, [q.word.id]);
    expect(game.answers, hasLength(2));
  });

  test('không trả lời: hết giờ từng câu tính là sai, ván dừng đúng 60 giây', () {
    final game = newGame();
    var ticks = 0;
    while (game.phase != ReflexPhase.finished) {
      game.tick(step);
      ticks++;
    }
    expect(step * ticks, ReflexGame.roundLength);
    expect(game.score, 0);
    expect(game.answers, hasLength(8)); // mỗi câu 6 giây + 1,2 giây xem đáp án
    expect(game.answer(words.first), isNull);
  });

  test('từ yếu được hỏi nhiều hơn; bài nghe cho thêm thời gian', () {
    final game = newGame(weights: {'w0': 9, for (var i = 1; i < 12; i++) 'w$i': 1});
    final asked = <String, int>{};
    while (game.phase != ReflexPhase.finished) {
      asked.update(game.question.word.id, (n) => n + 1, ifAbsent: () => 1);
      game.answer(game.question.word);
      game.tick(const Duration(milliseconds: 250));
    }
    final others = asked.entries.where((e) => e.key != 'w0').map((e) => e.value);
    expect(asked['w0'], greaterThan(others.reduce(max)));
    expect(newGame(mode: ReflexMode.listen).questionLimit, greaterThan(newGame().questionLimit));
  });
}
