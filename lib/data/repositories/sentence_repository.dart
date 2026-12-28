import 'dart:convert';
import 'dart:math';

import 'package:collection/collection.dart';
import 'package:drift/drift.dart';

import '../../core/utils/clock.dart';
import '../content/content_models.dart';
import '../db/app_database.dart';
import '../models/lesson.dart';
import '../models/sentence.dart';
import '../models/srs_card.dart';
import '../models/word.dart';
import '../sentences/sentence_bank.dart';
import '../srs/srs_scheduler.dart';
import 'srs_repository.dart';
import 'stats_repository.dart';
import 'word_repository.dart';

/// Kho câu đã mở cho người học, cùng lịch ôn từng câu.
class SentenceRepository {
  SentenceRepository(
    this._db, {
    required StatsRepository stats,
    SrsScheduler? scheduler,
    DateTime Function()? clock,
    Random? random,
  })  : _stats = stats,
        _scheduler = scheduler ?? SrsScheduler(),
        _now = clock ?? AppClock.now,
        _random = random ?? Random();

  final AppDatabase _db;
  final StatsRepository _stats;
  final SrsScheduler _scheduler;
  final DateTime Function() _now;
  final Random _random;

  /// Từ người học đã gặp: có trong bộ thẻ, hoặc thuộc cấp thấp hơn cấp đang
  /// học (người bắt đầu từ HSK 2 không phải học lại HSK 1 mới có câu).
  Future<List<Word>> knownWords() async => _known(await _allWords());

  Future<List<Word>> _allWords() async =>
      (await (_db.select(_db.words)..orderBy([(t) => OrderingTerm(expression: t.id)])).get())
          .map(WordRepository.toWord)
          .toList();

  Future<List<Word>> _known(List<Word> all) async {
    final inDeck = {for (final c in await _db.select(_db.cards).get()) c.wordId};
    final passed = {
      for (final p in await _db.select(_db.lessonProgress).get())
        if (p.bestScore >= kPassScore) p.lessonId,
    };
    final currentLevel = all
        .where((w) => passed.contains(w.lessonId))
        .fold(0, (highest, w) => max(highest, w.level));
    return all.where((w) => inDeck.contains(w.id) || w.level < currentLevel).toList();
  }

  /// Các câu mà mọi từ trong đó người học đều đã gặp, và thuộc bài đã học tới:
  /// câu toàn từ dễ vẫn có thể dùng ngữ pháp của bài sau.
  Future<List<Sentence>> unlocked() async {
    final all = await _allWords();
    final knownWords = await _known(all);
    if (knownWords.isEmpty) return const [];
    final known = {for (final w in knownWords) w.hanzi};
    final reached = {for (final w in knownWords) w.lessonId};
    return SentenceBank(all)
        .build(await _rawSentences(all))
        .where((s) =>
            reached.contains(s.lessonId) &&
            s.tokens.any((t) => t.inDictionary) &&
            s.tokens.every((t) => !t.inDictionary || known.contains(t.hanzi)))
        .toList();
  }

  Future<List<RawSentence>> _rawSentences(List<Word> words) async {
    RawSentence fromExample(ExampleSentence e, String lessonId) =>
        RawSentence(hanzi: e.hanzi, pinyin: e.pinyin, vi: e.vi, lessonId: lessonId);

    final raws = [
      for (final w in words)
        for (final e in w.examples) fromExample(e, w.lessonId),
    ];
    for (final row in await _db.select(_db.grammarPoints).get()) {
      final grammar =
          GrammarContent.fromJson(jsonDecode(row.contentJson) as Map<String, dynamic>);
      raws.addAll(grammar.examples.map((e) => fromExample(e, row.lessonId)));
    }
    for (final row in await _db.select(_db.lessons).get()) {
      final json = jsonDecode(row.contentJson) as Map<String, dynamic>;
      for (final d in json['dialogue'] as List? ?? const []) {
        final line = DialogueLine.fromJson(d as Map<String, dynamic>);
        raws.add(RawSentence(
            hanzi: line.hanzi, pinyin: line.pinyin, vi: line.vi, lessonId: row.id));
      }
      for (final s in json['sentences'] as List? ?? const []) {
        final order = OrderSentence.fromJson(s as Map<String, dynamic>);
        raws.add(RawSentence(
            hanzi: order.hanzi, vi: order.vi, lessonId: row.id, tokens: order.tokens));
      }
    }
    // Câu lặp ở nhiều bài thì tính theo bài sớm nhất.
    return raws.sortedBy((r) => r.lessonId);
  }

  Future<Map<String, SentenceCardRow>> _cards(SentenceSkill skill) async => {
        for (final c in await (_db.select(_db.sentenceCards)
              ..where((t) => t.skill.equalsValue(skill)))
            .get())
          c.sentenceKey: c,
      };

  Future<SentenceCounts> counts(SentenceSkill skill) async {
    final sentences = await unlocked();
    final cards = await _cards(skill);
    final now = _now();
    final seen = sentences.map((s) => cards[s.key]).nonNulls;
    return SentenceCounts(
      unlocked: sentences.length,
      due: seen.where((c) => !c.due.isAfter(now)).length,
      fresh: sentences.length - seen.length,
    );
  }

  /// Chọn câu cho một lượt: câu đến hạn trước, rồi câu mới của bài gần đây
  /// nhất (củng cố từ vừa học), còn thiếu thì ôn sớm câu sắp đến hạn.
  List<SentenceItem> _pick(
    List<Sentence> sentences,
    Map<String, SentenceCardRow> cards,
    SentenceSkill skill,
    int size,
  ) {
    final now = _now();
    // Xáo trước rồi mới sắp theo bài, để câu cùng một bài không lặp thứ tự.
    final order = {
      for (final (i, s) in (List.of(sentences)..shuffle(_random)).indexed) s.key: i,
    };
    final fresh = sentences.where((s) => !cards.containsKey(s.key)).toList()
      ..sort((a, b) {
        final byLesson = b.lessonId.compareTo(a.lessonId);
        return byLesson != 0 ? byLesson : order[a.key]!.compareTo(order[b.key]!);
      });
    final seen = sentences.where((s) => cards.containsKey(s.key)).toList()
      ..sort((a, b) => cards[a.key]!.due.compareTo(cards[b.key]!.due));
    final due = seen.where((s) => !cards[s.key]!.due.isAfter(now));
    final early = seen.where((s) => cards[s.key]!.due.isAfter(now));
    return [
      for (final s in [...due, ...fresh, ...early].take(size))
        SentenceItem(sentence: s, skill: skill, card: _toCard(s.key, cards[s.key], now)),
    ];
  }

  /// Câu cho một lượt luyện, kèm toàn bộ câu và từ đã mở (nguồn đáp án nhiễu).
  Future<({List<SentenceItem> items, List<Sentence> pool, List<Word> words})> session(
    SentenceSkill skill, {
    required int size,
  }) async {
    final pool = await unlocked();
    return (
      items: _pick(pool, await _cards(skill), skill, size),
      pool: pool,
      words: await knownWords(),
    );
  }

  /// Ghi kết quả một câu và trả về câu với lịch ôn mới.
  Future<SentenceItem> record(SentenceItem item, Rating rating) => _db.transaction(() async {
        final after = _scheduler.review(item.card, rating, _now());
        await _db.into(_db.sentenceCards).insertOnConflictUpdate(SentenceCardsCompanion.insert(
              sentenceKey: item.sentence.key,
              skill: item.skill,
              stability: Value(after.stability),
              difficulty: Value(after.difficulty),
              due: after.due,
              state: Value(after.state.value),
              step: Value(after.step),
              reps: Value(after.reps),
              lapses: Value(after.lapses),
              lastReview: Value(after.lastReview),
            ));
        await _stats.add(xp: SrsRepository.xpFor(rating), reviews: 1);
        return SentenceItem(sentence: item.sentence, skill: item.skill, card: after);
      });

  static SrsCard _toCard(String key, SentenceCardRow? row, DateTime now) => row == null
      ? SrsCard(id: 0, wordId: key, skill: CardSkill.read, due: now)
      : SrsCard(
          id: 0,
          wordId: key,
          skill: CardSkill.read,
          stability: row.stability,
          difficulty: row.difficulty,
          due: row.due,
          state: CardState.fromValue(row.state),
          step: row.step,
          reps: row.reps,
          lapses: row.lapses,
          lastReview: row.lastReview,
        );
}
