import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:simple_chinese/core/pinyin/pinyin.dart';
import 'package:simple_chinese/data/models/custom_deck.dart';
import 'package:simple_chinese/data/models/word.dart';
import 'package:simple_chinese/features/practice/practice_builder.dart';
import 'package:simple_chinese/features/practice/practice_models.dart';

DeckEntry entry(String hanzi, String pinyin, String meaning, {WordStat stat = WordStat.empty}) =>
    DeckEntry(
      CustomWord(deckId: 'd', id: hanzi, hanzi: hanzi, pinyin: pinyin, meaningVi: meaning),
      stat,
    );

final deck = [
  entry('你好', 'nǐ hǎo', 'xin chào'),
  entry('谢谢', 'xiè xie', 'cảm ơn'),
  entry('再见', 'zài jiàn', 'tạm biệt'),
  entry('老师', 'lǎo shī', 'giáo viên'),
  entry('学生', 'xué sheng', 'học sinh'),
  entry('朋友', 'péng you', 'bạn bè'),
  entry('他', 'tā', 'anh ấy'),
  entry('她', 'tā', 'cô ấy'),
];

List<List<Word>> poolOf(List<DeckEntry> es) => [
      [for (final e in es) e.word.toWord()],
    ];

void main() {
  final pool = poolOf(deck);

  test('mọi dạng trắc nghiệm: đáp án đúng nằm đúng chỉ số, không lựa chọn trùng', () {
    for (var seed = 0; seed < 30; seed++) {
      final b = PracticeBuilder(random: Random(seed));
      for (final mode in [
        PracticeMode.hanziToMeaning,
        PracticeMode.meaningToHanzi,
        PracticeMode.hanziToPinyin,
        PracticeMode.pinyinToHanzi,
        PracticeMode.listenToHanzi,
      ]) {
        for (final q in b.build(deck, mode, pool: pool).cast<ChoiceQuestion>()) {
          final w = q.entry.word;
          final expected = switch (q.answerFace) {
            Face.meaning => w.meaningVi,
            Face.pinyin => w.pinyin,
            _ => w.hanzi,
          };
          expect(q.options[q.correctIndex], expected, reason: '$mode seed $seed');
          expect(q.options.toSet(), hasLength(q.options.length));
          expect(q.options, hasLength(4));
        }
      }
    }
  });

  test('hỏi bằng pinyin / âm thanh không đưa từ đồng âm vào lựa chọn', () {
    for (var seed = 0; seed < 30; seed++) {
      final b = PracticeBuilder(random: Random(seed));
      final he = deck.firstWhere((e) => e.word.hanzi == '他');
      for (final mode in [PracticeMode.pinyinToHanzi, PracticeMode.listenToHanzi]) {
        final q = b.single(he, mode, pool) as ChoiceQuestion;
        expect(q.options, isNot(contains('她')));
      }
    }
  });

  test('chọn pinyin có phương án chỉ khác thanh', () {
    for (var seed = 0; seed < 10; seed++) {
      final q = PracticeBuilder(random: Random(seed))
          .single(deck.first, PracticeMode.hanziToPinyin, pool) as ChoiceQuestion;
      final toneOnly = q.options
          .where((o) => o != 'nǐ hǎo' && stripTones(o) == stripTones('nǐ hǎo'));
      expect(toneOnly, isNotEmpty);
    }
  });

  test('bộ từ ít từ vẫn đủ lựa chọn nhờ tầng pool dự phòng', () {
    final tiny = [entry('书', 'shū', 'sách')];
    final q = PracticeBuilder(random: Random(2)).single(
      tiny.single,
      PracticeMode.hanziToMeaning,
      [poolOf(tiny).single, poolOf(deck).single],
    ) as ChoiceQuestion;
    expect(q.options, hasLength(4));
    expect(q.options[q.correctIndex], 'sách');
  });

  test('ghép chữ: ô chữ chứa đủ các chữ của đáp án + chữ nhiễu', () {
    final q = PracticeBuilder(random: Random(3))
        .single(deck.first, PracticeMode.buildHanzi, pool) as BuildHanziQuestion;
    expect(q.answer, ['你', '好']);
    expect(q.tiles, containsAll(['你', '好']));
    expect(q.tiles.length, inInclusiveRange(6, 8));
  });

  test('nối cặp: chia ván ≤5, không 2 từ cùng vế phải; dư 1 từ → trắc nghiệm', () {
    final b = PracticeBuilder(random: Random(4));
    final qs = b.build(deck, PracticeMode.matchPinyin, pool: pool);
    final matches = qs.whereType<MatchQuestion>().toList();
    for (final m in matches) {
      expect(m.entries.length, inInclusiveRange(2, 5));
      expect(m.entries.map((e) => e.word.pinyin).toSet(), hasLength(m.entries.length),
          reason: '他/她 cùng pinyin "tā" không được chung ván');
    }
    // Mỗi từ xuất hiện đúng 1 lần.
    final all = qs.expand((q) => q.entries).map((e) => e.word.id).toList();
    expect(all.toSet(), hasLength(deck.length));
    expect(all, hasLength(deck.length));

    final single = b.build(deck.take(1).toList(), PracticeMode.matchMeaning, pool: pool);
    expect(single.single, isA<ChoiceQuestion>());
  });

  test('pick: ưu tiên từ đang sai, giới hạn số từ, lọc chỉ từ sai', () {
    const weak = WordStat(correct: 1, wrong: 2, streak: 0);
    const known = WordStat(correct: 5, streak: 4);
    final es = [
      entry('一', 'yī', 'một', stat: known),
      entry('二', 'èr', 'hai', stat: weak),
      entry('三', 'sān', 'ba'),
      entry('四', 'sì', 'bốn', stat: weak),
    ];
    final b = PracticeBuilder(random: Random(5));
    expect(b.pick(es, limit: 2).map((e) => e.word.id).toSet(), {'二', '四'});
    expect(b.pick(es, weakOnly: true).map((e) => e.word.id).toSet(), {'二', '四'});
    expect(b.pick(es), hasLength(4));
  });

  test('tổng hợp: từ mới lật thẻ, từ đã thuộc phải nhớ lại chủ động', () {
    final b = PracticeBuilder(random: Random(6));
    expect(b.mixedModeFor(entry('一', 'yī', 'một')), PracticeMode.flashcard);
    const known = WordStat(correct: 5, streak: 4);
    for (var i = 0; i < 20; i++) {
      expect(
        b.mixedModeFor(entry('一', 'yī', 'một', stat: known)),
        isIn([
          PracticeMode.typePinyin,
          PracticeMode.dictation,
          PracticeMode.buildHanzi,
          PracticeMode.meaningToHanzi,
        ]),
      );
    }
  });

  test('làm lại: nối cặp → trắc nghiệm tương ứng', () {
    final b = PracticeBuilder(random: Random(7));
    final q = b.retry(deck.first, PracticeMode.matchPinyin, pool) as ChoiceQuestion;
    expect(q.answerFace, Face.pinyin);
  });
}
