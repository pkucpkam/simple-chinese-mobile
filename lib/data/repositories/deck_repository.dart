import 'package:drift/drift.dart';

import '../../core/pinyin/pinyin.dart';
import '../db/app_database.dart';
import '../models/custom_deck.dart';
import '../remote/firestore_rest.dart';

/// Bộ từ tự tạo: đọc/ghi DB cục bộ + nhận dữ liệu đồng bộ từ Firestore.
class DeckRepository {
  DeckRepository(this._db, {DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  /// Danh sách bộ từ kèm số từ / đã thuộc / đang sai. Tự cập nhật khi đồng bộ
  /// hoặc sau mỗi lần luyện tập.
  Stream<List<CustomDeck>> watchDecks() => _db
      .customSelect(
        'SELECT d.id, d.title, d.description, d.sort_order, '
        '(SELECT COUNT(*) FROM custom_words w WHERE w.deck_id = d.id) AS total, '
        '(SELECT COUNT(*) FROM custom_words w JOIN custom_word_stats s '
        '  ON s.deck_id = w.deck_id AND s.word_id = w.id '
        '  WHERE w.deck_id = d.id AND s.streak >= ${WordStat.knownStreak}) AS known, '
        '(SELECT COUNT(*) FROM custom_words w JOIN custom_word_stats s '
        '  ON s.deck_id = w.deck_id AND s.word_id = w.id '
        '  WHERE w.deck_id = d.id AND s.streak = 0 AND s.wrong > 0) AS weak '
        'FROM custom_decks d ORDER BY d.sort_order, d.title',
        readsFrom: {_db.customDecks, _db.customWords, _db.customWordStats},
      )
      .watch()
      .map((rows) => [
            for (final r in rows)
              CustomDeck(
                id: r.read<String>('id'),
                title: r.read<String>('title'),
                description: r.read<String>('description'),
                order: r.read<int>('sort_order'),
                total: r.read<int>('total'),
                known: r.read<int>('known'),
                weak: r.read<int>('weak'),
              ),
          ]);

  Stream<CustomDeck?> watchDeck(String id) =>
      watchDecks().map((all) => all.where((d) => d.id == id).firstOrNull);

  /// Các từ của một bộ (theo thứ tự trên trang admin) kèm kết quả luyện tập.
  Stream<List<DeckEntry>> watchEntries(String deckId) {
    final q = _db.select(_db.customWords).join([
      leftOuterJoin(
        _db.customWordStats,
        _db.customWordStats.deckId.equalsExp(_db.customWords.deckId) &
            _db.customWordStats.wordId.equalsExp(_db.customWords.id),
      ),
    ])
      ..where(_db.customWords.deckId.equals(deckId))
      ..orderBy([OrderingTerm(expression: _db.customWords.order)]);
    return q.watch().map((rows) => [
          for (final r in rows)
            DeckEntry(
              _toWord(r.readTable(_db.customWords)),
              _toStat(r.readTableOrNull(_db.customWordStats)),
            ),
        ]);
  }

  Future<List<DeckEntry>> entries(String deckId) => watchEntries(deckId).first;

  /// Mọi từ của mọi bộ — nguồn đáp án nhiễu khi bộ từ quá ít từ.
  Future<List<CustomWord>> allWords() async =>
      (await _db.select(_db.customWords).get()).map(_toWord).toList();

  /// Ghi kết quả một lần trả lời.
  Future<void> recordAnswer({
    required String deckId,
    required String wordId,
    required bool correct,
  }) async {
    final t = _db.customWordStats;
    final old = await (_db.select(t)
          ..where((s) => s.deckId.equals(deckId) & s.wordId.equals(wordId)))
        .getSingleOrNull();
    await _db.into(t).insertOnConflictUpdate(CustomWordStatsCompanion.insert(
          deckId: deckId,
          wordId: wordId,
          correct: Value((old?.correct ?? 0) + (correct ? 1 : 0)),
          wrong: Value((old?.wrong ?? 0) + (correct ? 0 : 1)),
          streak: Value(correct ? (old?.streak ?? 0) + 1 : 0),
          lastSeen: Value(_now()),
        ));
  }

  /// Xoá kết quả luyện tập của một bộ (học lại từ đầu).
  Future<void> resetStats(String deckId) =>
      (_db.delete(_db.customWordStats)..where((s) => s.deckId.equals(deckId))).go();

  /// Thay toàn bộ bộ từ bằng dữ liệu đồng bộ. Kết quả luyện tập giữ nguyên.
  Future<void> replaceAll(List<RemoteDeck> decks) => _db.transaction(() async {
        await _db.delete(_db.customWords).go();
        await _db.delete(_db.customDecks).go();
        await _db.batch((b) {
          b.insertAll(_db.customDecks, [
            for (final d in decks)
              CustomDecksCompanion.insert(
                id: d.id,
                title: d.title,
                description: Value(d.description),
                order: Value(d.order),
                version: Value(d.version),
              ),
          ]);
          b.insertAll(_db.customWords, [
            for (final d in decks)
              for (final w in d.words)
                CustomWordsCompanion.insert(
                  deckId: d.id,
                  id: w.id,
                  order: w.order,
                  hanzi: w.hanzi,
                  pinyin: w.pinyin,
                  meaningVi: w.meaningVi,
                  hanViet: Value(w.hanViet),
                  note: Value(w.note),
                ),
          ]);
        });
      });

  static CustomWord _toWord(CustomWordRow r) => CustomWord(
        deckId: r.deckId,
        id: r.id,
        order: r.order,
        hanzi: r.hanzi,
        pinyin: r.pinyin,
        meaningVi: r.meaningVi,
        hanViet: r.hanViet,
        note: r.note,
      );

  static WordStat _toStat(CustomWordStatRow? r) => r == null
      ? WordStat.empty
      : WordStat(correct: r.correct, wrong: r.wrong, streak: r.streak, lastSeen: r.lastSeen);
}

/// Bộ từ đọc từ Firestore (`decks/{id}`), đã làm sạch.
class RemoteDeck {
  const RemoteDeck({
    required this.id,
    required this.title,
    this.description = '',
    this.order = 0,
    this.version = 0,
    this.words = const [],
  });

  final String id;
  final String title;
  final String description;
  final int order;
  final int version;
  final List<CustomWord> words;

  /// Đọc document `decks/{id}`:
  /// `{ title, description, order, version, words: [{id, hanzi, pinyin, meaningVi, hanViet, note}] }`.
  ///
  /// Dễ tính với dữ liệu nhập tay: bỏ từ thiếu chữ Hán hoặc nghĩa, nhận pinyin
  /// dạng số ("ni3 hao3") và đổi sang có dấu, tự sinh id nếu thiếu, bỏ id trùng.
  factory RemoteDeck.fromDoc(FirestoreDoc doc) {
    final d = doc.data;
    String str(Map m, String k) => (m[k] is String ? m[k] as String : '').trim();
    final words = <CustomWord>[];
    final ids = <String>{};
    for (final raw in (d['words'] as List? ?? const [])) {
      if (raw is! Map) continue;
      final hanzi = str(raw, 'hanzi');
      final meaning = str(raw, 'meaningVi');
      if (hanzi.isEmpty || meaning.isEmpty) continue;
      var id = str(raw, 'id');
      if (id.isEmpty) id = hanzi;
      if (!ids.add(id)) continue;
      words.add(CustomWord(
        deckId: doc.id,
        id: id,
        order: words.length,
        hanzi: hanzi,
        pinyin: normalizePinyin(str(raw, 'pinyin')),
        meaningVi: meaning,
        hanViet: str(raw, 'hanViet'),
        note: str(raw, 'note'),
      ));
    }
    final title = str(d, 'title');
    return RemoteDeck(
      id: doc.id,
      title: title.isEmpty ? doc.id : title,
      description: str(d, 'description'),
      order: d['order'] is int ? d['order'] as int : 0,
      version: d['version'] is int ? d['version'] as int : 0,
      words: words,
    );
  }
}

/// Pinyin nhập tay → dạng có dấu, tách âm tiết bằng 1 dấu cách.
/// "Ni3 hao3" → "nǐ hǎo"; "nǐ  hǎo" giữ nguyên (chỉ gọn khoảng trắng).
String normalizePinyin(String input) {
  final s = input.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (s.isEmpty) return s;
  if (!RegExp(r'[0-5]').hasMatch(s)) return s;
  // "ni3hao3" → "ni3 hao3" để mỗi âm tiết tách riêng (tô màu thanh, chấm điểm).
  final spaced = s.toLowerCase().replaceAllMapped(
        RegExp(r'([0-5])(?=[a-zü])'),
        (m) => '${m[1]} ',
      );
  return numberedToMarked(spaced);
}
