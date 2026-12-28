import 'dart:math';

import '../../data/models/word.dart';
import '../../data/repositories/reflex_repository.dart';

/// Cách ra đề của game phản xạ.
enum ReflexMode { read, listen }

enum ReflexPhase { asking, feedback, finished }

class ReflexQuestion {
  const ReflexQuestion({required this.word, required this.options});

  final Word word;

  /// Các từ để chọn nghĩa, chứa đúng một lần [word].
  final List<Word> options;
}

/// Luật chơi: 60 giây, trả lời càng nhiều càng tốt. Đúng liên tiếp thì điểm
/// thưởng tăng nhưng thời gian nghĩ mỗi câu ngắn lại.
///
/// Không tự chạy đồng hồ: màn hình gọi [tick], nhờ vậy test được mà không cần
/// chờ thật, và app xuống nền thì ván cũng đứng lại.
class ReflexGame {
  ReflexGame({
    required this.words,
    required this.mode,
    this.weights = const {},
    Random? random,
  })  : assert(words.length >= minWords),
        _random = random ?? Random() {
    _ask();
  }

  static const minWords = 8;
  static const optionCount = 4;
  static const roundLength = Duration(seconds: 60);
  static const _correctPause = Duration(milliseconds: 250);

  /// Sai thì dừng lâu hơn để kịp nhìn đáp án đúng.
  static const _wrongPause = Duration(milliseconds: 1200);
  static const _slowestLimit = Duration(milliseconds: 6000);
  static const _fastestLimit = Duration(milliseconds: 2500);
  static const _limitStep = Duration(milliseconds: 300);
  static const _listenExtra = Duration(milliseconds: 1500);
  static const _maxComboBonus = 10;

  /// Một từ không quay lại trong từng này câu.
  static const _repeatGap = 4;

  final List<Word> words;
  final ReflexMode mode;

  /// Từ có trọng số lớn hơn thì dễ được hỏi hơn (xem ReflexRepository.weightOf).
  final Map<String, double> weights;
  final Random _random;

  final List<ReflexAnswer> answers = [];
  final Map<String, Word> missed = {};
  final List<String> _recent = [];

  late ReflexQuestion question;
  ReflexPhase phase = ReflexPhase.asking;
  Duration remaining = roundLength;
  Duration _asked = Duration.zero;
  Duration _pause = Duration.zero;
  Word? picked;
  int score = 0;
  int combo = 0;
  int bestCombo = 0;

  int get correct => answers.where((a) => a.correct).length;
  double get accuracy => answers.isEmpty ? 0 : correct / answers.length;

  Duration get questionLimit {
    final shrunk = _slowestLimit - _limitStep * combo;
    final base = shrunk < _fastestLimit ? _fastestLimit : shrunk;
    return mode == ReflexMode.listen ? base + _listenExtra : base;
  }

  /// Phần thời gian còn lại của câu đang hỏi (1 → 0).
  double get questionLeft => phase == ReflexPhase.asking
      ? (1 - _asked.inMilliseconds / questionLimit.inMilliseconds).clamp(0, 1).toDouble()
      : 0;

  void tick(Duration elapsed) {
    if (phase == ReflexPhase.finished) return;
    remaining -= elapsed;
    if (remaining <= Duration.zero) {
      remaining = Duration.zero;
      phase = ReflexPhase.finished;
      return;
    }
    if (phase == ReflexPhase.asking) {
      _asked += elapsed;
      if (_asked >= questionLimit) answer(null);
    } else {
      _pause -= elapsed;
      if (_pause <= Duration.zero) _ask();
    }
  }

  /// Chọn đáp án; null = hết giờ của câu này. Trả về null nếu không phải lúc
  /// trả lời (đang hiện đáp án hoặc đã hết ván).
  bool? answer(Word? choice) {
    if (phase != ReflexPhase.asking) return null;
    final word = question.word;
    final correct = choice?.id == word.id;
    answers.add(ReflexAnswer(wordId: word.id, correct: correct, elapsed: _asked));
    picked = choice;
    if (correct) {
      score += 10 + 2 * min(combo, _maxComboBonus);
      combo++;
      bestCombo = max(bestCombo, combo);
    } else {
      combo = 0;
      missed[word.id] = word;
    }
    phase = ReflexPhase.feedback;
    _pause = correct ? _correctPause : _wrongPause;
    return correct;
  }

  void _ask() {
    final word = _nextWord();
    _recent.add(word.id);
    if (_recent.length > _repeatGap) _recent.removeAt(0);
    question = ReflexQuestion(word: word, options: _optionsFor(word));
    picked = null;
    _asked = Duration.zero;
    phase = ReflexPhase.asking;
  }

  Word _nextWord() {
    final candidates = words.where((w) => !_recent.contains(w.id)).toList();
    double weight(Word w) => weights[w.id] ?? ReflexRepository.weightOf(null);
    var target = _random.nextDouble() * candidates.fold(0.0, (sum, w) => sum + weight(w));
    for (final w in candidates) {
      target -= weight(w);
      if (target <= 0) return w;
    }
    return candidates.last;
  }

  List<Word> _optionsFor(Word word) {
    final meanings = {word.meaningVi};
    final wrong = <Word>[];
    for (final w in List.of(words)..shuffle(_random)) {
      if (wrong.length == optionCount - 1) break;
      // Từ đồng âm hoặc cùng chữ sẽ thành hai đáp án đều đúng.
      if (w.pinyin == word.pinyin || w.hanzi == word.hanzi) continue;
      if (meanings.add(w.meaningVi)) wrong.add(w);
    }
    return [word, ...wrong]..shuffle(_random);
  }
}
