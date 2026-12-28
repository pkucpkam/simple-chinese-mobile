import 'dart:math';

import '../../app/strings.dart';
import '../../data/models/sentence.dart';
import '../../data/models/srs_card.dart';
import '../../data/models/word.dart';
import '../../data/sentences/sentence_bank.dart';
import '../../data/srs/exercise_selector.dart';

/// Độ khó người học chọn. [auto] chọn theo mức nhớ của từng câu.
enum SentenceLevel {
  auto(S.levelAuto),
  easy(S.levelEasy),
  medium(S.levelMedium),
  hard(S.levelHard);

  const SentenceLevel(this.label);
  final String label;
}

/// Các dạng bài trên một câu.
enum SentenceExercise {
  /// Nhìn nghĩa Việt, ghép các ô từ thành câu Trung.
  buildFromMeaning(S.sentenceBuildPrompt),

  /// Nhìn nghĩa Việt, gõ từ còn thiếu.
  fillBlank(S.sentenceFillPrompt),

  /// Nhìn nghĩa Việt, tự gõ cả câu.
  typeFromMeaning(S.sentenceTypePrompt),

  /// Nghe câu, chọn nghĩa.
  listenChoose(S.sentenceListenChoosePrompt),

  /// Nghe câu, ghép lại bằng ô từ.
  listenBuild(S.sentenceListenBuildPrompt),

  /// Nghe câu, gõ lại cả câu.
  listenType(S.sentenceListenTypePrompt);

  const SentenceExercise(this.prompt);
  final String prompt;

  bool get usesTiles => this == buildFromMeaning || this == listenBuild;
  bool get usesTyping => this == fillBlank || this == typeFromMeaning || this == listenType;
}

/// Một bài tập đã dựng sẵn để hiển thị.
class SentenceTask {
  const SentenceTask({
    required this.item,
    required this.exercise,
    required this.accepted,
    this.choices = const [],
    this.blank,
  });

  final SentenceItem item;
  final SentenceExercise exercise;

  /// Các câu được chấm đúng: đáp án, và câu khác trong kho có cùng nghĩa Việt.
  final List<Sentence> accepted;

  /// Ô từ (đã xáo) hoặc các nghĩa để chọn, tuỳ dạng bài.
  final List<String> choices;

  /// Vị trí từ bị ẩn trong `tokens` của bài điền từ.
  final int? blank;

  Sentence get sentence => item.sentence;

  bool isCorrectChoice(String vi) => vi == sentence.vi;

  bool isCorrectTiles(List<String> tiles) {
    final answer = tiles.join();
    return accepted.any((s) => s.key == answer);
  }

  /// Nhận cả chữ Hán lẫn pinyin (không cần dấu), vì không phải máy nào cũng
  /// cài bàn phím tiếng Trung.
  bool isCorrectTyping(String input) {
    final hanzi = normalizeHanzi(input);
    if (hanzi.isEmpty) return false;
    final usesHanzi = RegExp(r'[\u4e00-\u9fff]').hasMatch(hanzi);
    bool matches(String expectedHanzi, String expectedPinyin) => usesHanzi
        ? hanzi == normalizeHanzi(expectedHanzi)
        : expectedPinyin.isNotEmpty && normalizePinyin(input) == normalizePinyin(expectedPinyin);

    if (blank case final i?) {
      final token = sentence.tokens[i];
      return matches(token.hanzi, token.pinyin);
    }
    return accepted.any((s) => matches(s.hanzi, s.pinyin));
  }

  /// Câu càng dài càng cần nhiều thời gian; lâu hơn mức này là chưa thành thạo.
  Duration get slowAfter => Duration(seconds: 8 + 4 * sentence.tokens.length);
}

/// Dựng bài tập từ câu. Truyền [random] cố định để test có kết quả xác định.
class SentenceTaskBuilder {
  SentenceTaskBuilder({required this.pool, required this.words, Random? random})
      : _random = random ?? Random();

  /// Các câu đã mở: nguồn nghĩa nhiễu và câu đồng nghĩa.
  final List<Sentence> pool;

  /// Các từ đã học: nguồn ô từ nhiễu.
  final List<Word> words;
  final Random _random;

  static const extraTiles = 3;
  static const choiceCount = 4;

  /// Hư từ: ẩn đi thì thường có nhiều đáp án hoặc quá dễ đoán.
  static const _particles = {'的', '了', '吗', '呢', '吧', '啊', '得', '地', '着', '过'};

  SentenceTask build(SentenceItem item, SentenceLevel level) {
    final exercise = _exerciseFor(item, level);
    return switch (exercise) {
      SentenceExercise.buildFromMeaning ||
      SentenceExercise.listenBuild =>
        _task(item, exercise, choices: _tiles(item.sentence)),
      SentenceExercise.listenChoose => _task(item, exercise, choices: _meanings(item.sentence)),
      SentenceExercise.fillBlank => _fillBlank(item),
      SentenceExercise.typeFromMeaning || SentenceExercise.listenType => _task(item, exercise),
    };
  }

  SentenceExercise _exerciseFor(SentenceItem item, SentenceLevel level) {
    final resolved = level == SentenceLevel.auto ? _levelOf(item.card) : level;
    return switch ((item.skill, resolved)) {
      (SentenceSkill.translate, SentenceLevel.medium) => SentenceExercise.fillBlank,
      (SentenceSkill.translate, SentenceLevel.hard) => SentenceExercise.typeFromMeaning,
      (SentenceSkill.translate, _) => SentenceExercise.buildFromMeaning,
      (SentenceSkill.listen, SentenceLevel.medium) => SentenceExercise.listenBuild,
      (SentenceSkill.listen, SentenceLevel.hard) => SentenceExercise.listenType,
      (SentenceSkill.listen, _) => SentenceExercise.listenChoose,
    };
  }

  /// Cùng ngưỡng với thẻ từ, để "yếu" và "chắc" có một nghĩa trong cả app.
  SentenceLevel _levelOf(SrsCard card) {
    if (card.state != CardState.review || card.stability < ExerciseSelector.weakBelow) {
      return SentenceLevel.easy;
    }
    return card.stability < ExerciseSelector.strongFrom
        ? SentenceLevel.medium
        : SentenceLevel.hard;
  }

  SentenceTask _task(
    SentenceItem item,
    SentenceExercise exercise, {
    List<String> choices = const [],
    int? blank,
  }) {
    final sentence = item.sentence;
    final meaning = normalizeMeaning(sentence.vi);
    // Nghe thì phải đúng câu đã đọc; dịch thì mọi câu cùng nghĩa đều đúng.
    final synonyms = item.skill == SentenceSkill.listen
        ? const <Sentence>[]
        : pool.where((s) => s.key != sentence.key && normalizeMeaning(s.vi) == meaning);
    return SentenceTask(
      item: item,
      exercise: exercise,
      accepted: [sentence, ...synonyms],
      choices: choices,
      blank: blank,
    );
  }

  List<String> _tiles(Sentence sentence) {
    final own = sentence.tokens.map((t) => t.hanzi).toList();
    final extras = (words.map((w) => w.hanzi).toSet()..removeAll(own)).toList()
      ..shuffle(_random);
    return [...own, ...extras.take(extraTiles)]..shuffle(_random);
  }

  /// Nghĩa nhiễu lấy từ câu có độ dài gần nhất, để không đoán được chỉ nhờ
  /// nghe câu dài hay ngắn.
  List<String> _meanings(Sentence sentence) {
    final seen = {normalizeMeaning(sentence.vi)};
    final candidates = List.of(pool)..shuffle(_random);
    int gap(Sentence s) => (s.tokens.length - sentence.tokens.length).abs();
    candidates.sort((a, b) => gap(a).compareTo(gap(b)));
    final wrong = [
      for (final s in candidates)
        if (seen.add(normalizeMeaning(s.vi))) s.vi,
    ].take(choiceCount - 1);
    return [sentence.vi, ...wrong]..shuffle(_random);
  }

  SentenceTask _fillBlank(SentenceItem item) {
    final tokens = item.sentence.tokens;
    final candidates = [
      for (final (i, t) in tokens.indexed)
        if (t.inDictionary && !_particles.contains(t.hanzi)) i,
    ];
    if (candidates.isEmpty) {
      return _task(item, SentenceExercise.buildFromMeaning, choices: _tiles(item.sentence));
    }
    return _task(
      item,
      SentenceExercise.fillBlank,
      blank: candidates[_random.nextInt(candidates.length)],
    );
  }
}
