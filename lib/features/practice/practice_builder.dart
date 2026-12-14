import 'dart:math';

import '../../core/pinyin/pinyin.dart';
import '../../data/models/custom_deck.dart';
import '../../data/models/word.dart';
import 'practice_models.dart';

/// Tạo câu hỏi cho một lượt luyện bộ từ. Hàm thuần — truyền [random] cố định
/// để test ra kết quả xác định.
class PracticeBuilder {
  PracticeBuilder({Random? random, this.optionCount = 4, this.matchSize = 5})
      : _random = random ?? Random();

  final Random _random;
  final int optionCount;
  final int matchSize;

  /// Chọn và sắp thứ tự từ cho lượt luyện: từ đang sai trước, rồi từ mới,
  /// đang học, đã thuộc (cùng nhóm thì trộn ngẫu nhiên).
  List<DeckEntry> pick(List<DeckEntry> entries, {int? limit, bool weakOnly = false}) {
    final groups = {for (final m in Mastery.values) m: <DeckEntry>[]};
    for (final e in entries) {
      groups[e.stat.mastery]!.add(e);
    }
    final ordered = [
      for (final m in [Mastery.weak, Mastery.fresh, Mastery.learning, Mastery.known])
        if (!weakOnly || m == Mastery.weak) ...(groups[m]!..shuffle(_random)),
    ];
    final taken = limit == null || limit >= ordered.length
        ? ordered
        : ordered.sublist(0, limit);
    // Trộn lại để từ sai không luôn nằm đầu lượt.
    return taken..shuffle(_random);
  }

  /// [pool]: nguồn đáp án nhiễu theo thứ tự ưu tiên (vd từ cùng bộ, từ bộ
  /// khác, từ HSK). Từ ở tầng trước được dùng trước.
  List<PracticeQuestion> build(
    List<DeckEntry> entries,
    PracticeMode mode, {
    required List<List<Word>> pool,
  }) {
    if (mode.isMatching) return _matching(entries, mode, pool);
    return [
      for (final e in entries)
        single(e, mode == PracticeMode.mixed ? mixedModeFor(e) : mode, pool),
    ];
  }

  /// Câu hỏi làm lại cho từ vừa sai (cuối lượt). Nối cặp → đổi sang trắc nghiệm
  /// tương ứng; lật thẻ giữ nguyên; còn lại cùng dạng nhưng đáp án xáo mới.
  PracticeQuestion retry(DeckEntry e, PracticeMode mode, List<List<Word>> pool) =>
      single(
        e,
        switch (mode) {
          PracticeMode.matchMeaning => PracticeMode.hanziToMeaning,
          PracticeMode.matchPinyin => PracticeMode.hanziToPinyin,
          PracticeMode.mixed => PracticeMode.hanziToMeaning,
          _ => mode,
        },
        pool,
      );

  /// Dạng bài cho một từ trong chế độ tổng hợp, theo mức nhớ: từ mới → lật
  /// thẻ; từ sai → nhận diện; càng thuộc → càng phải nhớ lại chủ động.
  PracticeMode mixedModeFor(DeckEntry e) {
    final options = switch (e.stat.mastery) {
      Mastery.fresh => [PracticeMode.flashcard],
      Mastery.weak => [
          PracticeMode.hanziToMeaning,
          PracticeMode.meaningToHanzi,
          PracticeMode.pinyinToHanzi,
          PracticeMode.listenToHanzi,
        ],
      Mastery.learning => [
          PracticeMode.hanziToPinyin,
          PracticeMode.meaningToHanzi,
          PracticeMode.listenToHanzi,
          PracticeMode.typePinyin,
          PracticeMode.buildHanzi,
        ],
      Mastery.known => [
          PracticeMode.typePinyin,
          PracticeMode.dictation,
          PracticeMode.buildHanzi,
          PracticeMode.meaningToHanzi,
        ],
    };
    return options[_random.nextInt(options.length)];
  }

  PracticeQuestion single(DeckEntry e, PracticeMode mode, List<List<Word>> pool) {
    ChoiceQuestion choice(Face prompt, Face answer) {
      final opts = _options(e.word.toWord(), answer, pool,
          avoidSamePinyin: prompt == Face.pinyin || prompt == Face.audio);
      final key = _value(e.word.toWord(), answer);
      return ChoiceQuestion(mode, e,
          prompt: prompt, answerFace: answer, options: opts, correctIndex: opts.indexOf(key));
    }

    return switch (mode) {
      PracticeMode.flashcard => FlashQuestion(e),
      PracticeMode.hanziToMeaning => choice(Face.hanzi, Face.meaning),
      PracticeMode.meaningToHanzi => choice(Face.meaning, Face.hanzi),
      PracticeMode.hanziToPinyin => choice(Face.hanzi, Face.pinyin),
      PracticeMode.pinyinToHanzi => choice(Face.pinyin, Face.hanzi),
      PracticeMode.listenToHanzi => choice(Face.audio, Face.hanzi),
      PracticeMode.typePinyin => TypePinyinQuestion(e),
      PracticeMode.dictation => TypePinyinQuestion(e, listen: true),
      PracticeMode.buildHanzi => BuildHanziQuestion(e, _tiles(e.word.hanzi, pool)),
      // Không gọi single() với các dạng nhóm; lùi về trắc nghiệm nghĩa.
      PracticeMode.matchMeaning ||
      PracticeMode.matchPinyin ||
      PracticeMode.mixed =>
        choice(Face.hanzi, Face.meaning),
    };
  }

  List<PracticeQuestion> _matching(
    List<DeckEntry> entries,
    PracticeMode mode,
    List<List<Word>> pool,
  ) {
    final right = mode == PracticeMode.matchPinyin ? Face.pinyin : Face.meaning;
    // Một ván không được có 2 từ trùng chữ Hán hoặc trùng vế phải (không
    // phân biệt được) → xếp vào ván khác.
    bool fits(List<DeckEntry> g, DeckEntry e) =>
        g.length < matchSize &&
        !g.any((x) =>
            x.word.hanzi == e.word.hanzi ||
            _norm(_value(x.word.toWord(), right)) ==
                _norm(_value(e.word.toWord(), right)));
    final groups = <List<DeckEntry>>[];
    for (final e in entries) {
      final g = groups.where((g) => fits(g, e)).firstOrNull;
      g == null ? groups.add([e]) : g.add(e);
    }
    // Ván chỉ 1 từ thì không nối được → chuyển thành trắc nghiệm.
    final rest = [
      for (final g in groups)
        if (g.length == 1) g.single,
    ];
    groups.removeWhere((g) => g.length == 1);
    final fallback = mode == PracticeMode.matchPinyin
        ? PracticeMode.hanziToPinyin
        : PracticeMode.hanziToMeaning;
    return [
      for (final g in groups) MatchQuestion(mode, g, right),
      for (final e in rest) single(e, fallback, pool),
    ];
  }

  /// Lựa chọn trắc nghiệm (đã trộn, chứa đúng 1 lần đáp án).
  List<String> _options(Word answer, Face face, List<List<Word>> pool,
      {bool avoidSamePinyin = false}) {
    final correct = _value(answer, face);
    final seen = {_norm(correct)};
    final out = <String>[correct];

    void tryAdd(String v) {
      if (out.length >= optionCount || v.trim().isEmpty) return;
      if (seen.add(_norm(v))) out.add(v);
    }

    // Chọn pinyin: thêm 1–2 phương án chỉ khác thanh để luyện nghe thanh.
    if (face == Face.pinyin) {
      final variants = toneVariants(answer.pinyin, _random.nextInt)
          .where((v) => v != answer.pinyin)
          .take(2);
      variants.forEach(tryAdd);
    }
    for (final tier in pool) {
      for (final w in List.of(tier)..shuffle(_random)) {
        if (out.length >= optionCount) break;
        if (w.hanzi == answer.hanzi) continue;
        // Hỏi bằng pinyin / âm thanh: loại từ đồng âm vì không thể phân biệt.
        if (avoidSamePinyin && _norm(w.pinyin) == _norm(answer.pinyin)) continue;
        tryAdd(_value(w, face));
      }
    }
    return out..shuffle(_random);
  }

  /// Ô chữ cho bài ghép chữ: các chữ của đáp án + chữ nhiễu, tổng 6–8 ô.
  List<String> _tiles(String hanzi, List<List<Word>> pool) {
    final answer = hanzi.runes.map(String.fromCharCode).toList();
    final target = (answer.length + 4).clamp(6, 8);
    final tiles = List.of(answer);
    final used = answer.toSet();
    for (final tier in pool) {
      for (final w in List.of(tier)..shuffle(_random)) {
        for (final ch in w.hanzi.runes.map(String.fromCharCode)) {
          if (tiles.length >= target) break;
          if (_isHan(ch) && used.add(ch)) tiles.add(ch);
        }
      }
    }
    return tiles..shuffle(_random);
  }

  static bool _isHan(String ch) {
    final c = ch.runes.first;
    return c >= 0x3400 && c <= 0x9FFF;
  }

  static String _value(Word w, Face face) => switch (face) {
        Face.hanzi || Face.audio => w.hanzi,
        Face.pinyin => w.pinyin,
        Face.meaning => w.meaningVi,
      };

  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r"[\s'’]+"), '');
}
