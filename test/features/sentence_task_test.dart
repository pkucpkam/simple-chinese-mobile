import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:simple_chinese/data/models/sentence.dart';
import 'package:simple_chinese/data/models/srs_card.dart';
import 'package:simple_chinese/data/models/word.dart';
import 'package:simple_chinese/data/sentences/sentence_bank.dart';
import 'package:simple_chinese/features/sentence/sentence_task.dart';

Word word(String hanzi, String pinyin) => Word(
      id: hanzi, hanzi: hanzi, pinyin: pinyin, hanViet: '', meaningVi: 'nghĩa $hanzi',
      level: 1, lessonId: 'hsk1-l01', mustWrite: false);

void main() {
  final words = [
    word('我', 'wǒ'), word('喜欢', 'xǐ huan'), word('喝', 'hē'), word('茶', 'chá'),
    word('你', 'nǐ'), word('会', 'huì'), word('说', 'shuō'), word('中文', 'zhōng wén'),
    word('汉语', 'hàn yǔ'), word('吗', 'ma'), word('女儿', 'nǚ ér'),
  ];
  RawSentence raw(String hanzi, String pinyin, String vi) =>
      RawSentence(hanzi: hanzi, pinyin: pinyin, vi: vi, lessonId: 'hsk1-l01');
  final pool = SentenceBank(words).build([
    raw('我喜欢喝茶。', 'wǒ xǐ huan hē chá.', 'Tôi thích uống trà.'),
    raw('你会说中文吗？', 'nǐ huì shuō zhōng wén ma?', 'Bạn biết nói tiếng Trung không?'),
    raw('你会说汉语吗？', 'nǐ huì shuō hàn yǔ ma?', 'Bạn biết nói tiếng Trung không?'),
    raw('我喝茶。', 'wǒ hē chá.', 'Tôi uống trà.'),
    raw('我说中文。', 'wǒ shuō zhōng wén.', 'Tôi nói tiếng Trung.'),
    raw('你好', 'nǐ hǎo', 'Chào bạn'),
  ]);
  final builder = SentenceTaskBuilder(pool: pool, words: words, random: Random(3));

  SentenceItem item(int i, SentenceSkill skill, {double stability = 0}) => SentenceItem(
        sentence: pool[i],
        skill: skill,
        card: SrsCard(
          id: 0, wordId: pool[i].key, skill: CardSkill.read, due: DateTime(2026),
          stability: stability,
          state: stability == 0 ? CardState.fresh : CardState.review),
      );

  test('tách từ: lấy từ dài nhất, phần lạ gom thành một mảnh', () {
    expect(SentenceBank(words).segment('王小明喜欢喝茶'), ['王小明', '喜欢', '喝', '茶']);
  });

  test('tự động: câu càng thuộc thì bài càng khó', () {
    SentenceExercise auto(SentenceSkill skill, double stability) =>
        builder.build(item(0, skill, stability: stability), SentenceLevel.auto).exercise;
    expect([for (final s in [0.0, 5.0, 20.0]) auto(SentenceSkill.translate, s)], [
      SentenceExercise.buildFromMeaning,
      SentenceExercise.fillBlank,
      SentenceExercise.typeFromMeaning,
    ]);
    expect([for (final s in [0.0, 5.0, 20.0]) auto(SentenceSkill.listen, s)], [
      SentenceExercise.listenChoose,
      SentenceExercise.listenBuild,
      SentenceExercise.listenType,
    ]);
  });

  test('ghép ô: đủ ô của đáp án, có ô thừa, sai thứ tự là sai', () {
    final task = builder.build(item(0, SentenceSkill.translate), SentenceLevel.easy);
    expect(task.choices, containsAll(['我', '喜欢', '喝', '茶']));
    expect(task.choices, hasLength(4 + SentenceTaskBuilder.extraTiles));
    expect(task.isCorrectTiles(['我', '喜欢', '喝', '茶']), isTrue);
    expect(task.isCorrectTiles(['喜欢', '我', '喝', '茶']), isFalse);
    expect(task.isCorrectTiles(['我', '喜欢', '喝']), isFalse);
  });

  test('tự gõ: nhận chữ Hán, pinyin có hoặc không dấu; bỏ qua dấu câu', () {
    final task = builder.build(item(0, SentenceSkill.translate), SentenceLevel.hard);
    for (final ok in ['我喜欢喝茶', '我喜欢喝茶。', 'wo xihuan he cha', 'Wo3 xi3huan5 he1 cha2',
        'wǒ xǐhuan hē chá']) {
      expect(task.isCorrectTyping(ok), isTrue, reason: ok);
    }
    for (final bad in ['我喝茶', 'wo he cha', '', '123', '。']) {
      expect(task.isCorrectTyping(bad), isFalse, reason: bad);
    }
  });

  test('dịch: câu khác cùng nghĩa cũng đúng; nghe: chỉ đúng câu đã đọc', () {
    final translate = builder.build(item(1, SentenceSkill.translate), SentenceLevel.hard);
    final listen = builder.build(item(1, SentenceSkill.listen), SentenceLevel.hard);
    expect(translate.isCorrectTyping('你会说汉语吗'), isTrue);
    expect(listen.isCorrectTyping('你会说汉语吗'), isFalse);
  });

  test('điền từ: không ẩn hư từ, chỉ chấm từ bị ẩn', () {
    for (var i = 0; i < 20; i++) {
      final task = builder.build(item(1, SentenceSkill.translate), SentenceLevel.medium);
      final hidden = task.sentence.tokens[task.blank!];
      expect(hidden.hanzi, isNot('吗'));
      expect(task.isCorrectTyping(hidden.hanzi), isTrue);
      expect(task.isCorrectTyping(hidden.pinyin), isTrue);
      expect(task.isCorrectTyping('茶'), isFalse);
    }
  });

  test('nghe chọn nghĩa: 4 nghĩa khác nhau, có đáp án', () {
    final task = builder.build(item(1, SentenceSkill.listen), SentenceLevel.easy);
    expect(task.choices.toSet(), hasLength(4));
    expect(task.choices.where(task.isCorrectChoice), hasLength(1));
  });
}
