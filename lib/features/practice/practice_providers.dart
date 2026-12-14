import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/models/custom_deck.dart';
import '../../data/models/word.dart';
import '../../data/providers.dart';
import 'practice_builder.dart';
import 'practice_models.dart';

part 'practice_providers.g.dart';

@riverpod
Stream<List<CustomDeck>> customDecks(Ref ref) =>
    ref.watch(deckRepositoryProvider).watchDecks();

@riverpod
Stream<CustomDeck?> customDeck(Ref ref, String id) =>
    ref.watch(deckRepositoryProvider).watchDeck(id);

@riverpod
Stream<List<DeckEntry>> deckEntries(Ref ref, String deckId) =>
    ref.watch(deckRepositoryProvider).watchEntries(deckId);

/// Trạng thái một lượt luyện.
class PracticeState {
  const PracticeState({
    required this.questions,
    this.index = 0,
    this.answered = 0,
    this.correct = 0,
    this.wrong = const {},
    this.retries = const {},
  });

  final List<PracticeQuestion> questions;
  final int index;
  final int answered;
  final int correct;

  /// Các từ đã trả lời sai ít nhất một lần trong lượt (theo id).
  final Map<String, CustomWord> wrong;

  /// Số lần đã cho làm lại theo id từ.
  final Map<String, int> retries;

  bool get isEmpty => questions.isEmpty;
  bool get finished => index >= questions.length;
  PracticeQuestion? get current => finished ? null : questions[index];
  double get progress => questions.isEmpty ? 0 : index / questions.length;
  double get accuracy => answered == 0 ? 0 : correct / answered;

  PracticeState copyWith({
    List<PracticeQuestion>? questions,
    int? index,
    int? answered,
    int? correct,
    Map<String, CustomWord>? wrong,
    Map<String, int>? retries,
  }) =>
      PracticeState(
        questions: questions ?? this.questions,
        index: index ?? this.index,
        answered: answered ?? this.answered,
        correct: correct ?? this.correct,
        wrong: wrong ?? this.wrong,
        retries: retries ?? this.retries,
      );
}

/// Điều khiển một lượt luyện bộ từ. autoDispose: mỗi lần mở màn là lượt mới.
@riverpod
class PracticeSession extends _$PracticeSession {
  /// Mỗi từ sai được làm lại tối đa 1 lần cuối lượt.
  static const maxRetries = 1;

  final _builder = PracticeBuilder();
  List<List<Word>> _pool = const [];

  @override
  Future<PracticeState> build(
    String deckId,
    PracticeMode mode, {
    int? limit,
    bool weakOnly = false,
  }) async {
    final decks = ref.read(deckRepositoryProvider);
    final entries = await decks.entries(deckId);
    // Đáp án nhiễu: ưu tiên từ cùng bộ, rồi từ các bộ khác, cuối cùng là HSK
    // (để bộ ít từ vẫn đủ 4 lựa chọn).
    final others = [
      for (final w in await decks.allWords())
        if (w.deckId != deckId) w.toWord(),
    ];
    final hsk = await ref.read(wordRepositoryProvider).byLevel(1);
    _pool = [
      [for (final e in entries) e.word.toWord()],
      others,
      hsk,
    ];
    final picked = _builder.pick(entries, limit: limit, weakOnly: weakOnly);
    return PracticeState(questions: _builder.build(picked, mode, pool: _pool));
  }

  /// Chấm một từ (nối cặp gọi nhiều lần trong cùng một câu).
  Future<void> answer(DeckEntry entry, bool correct) async {
    await ref.read(deckRepositoryProvider).recordAnswer(
          deckId: entry.word.deckId,
          wordId: entry.word.id,
          correct: correct,
        );
    final s = state.requireValue;
    var questions = s.questions;
    var retries = s.retries;
    var wrong = s.wrong;
    if (!correct) {
      wrong = {...wrong, entry.word.id: entry.word};
      final used = retries[entry.word.id] ?? 0;
      if (used < maxRetries) {
        questions = [
          ...questions,
          _builder.retry(entry, s.current?.mode ?? PracticeMode.hanziToMeaning, _pool),
        ];
        retries = {...retries, entry.word.id: used + 1};
      }
    }
    state = AsyncData(s.copyWith(
      questions: questions,
      retries: retries,
      wrong: wrong,
      answered: s.answered + 1,
      correct: s.correct + (correct ? 1 : 0),
    ));
  }

  void next() {
    final s = state.requireValue;
    state = AsyncData(s.copyWith(index: s.index + 1));
  }
}
