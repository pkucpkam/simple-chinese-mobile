import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simple_chinese/data/content/content_importer.dart';
import 'package:simple_chinese/data/content/content_source.dart';
import 'package:simple_chinese/data/db/app_database.dart';
import 'package:simple_chinese/data/repositories/sentence_repository.dart';
import 'package:simple_chinese/data/repositories/stats_repository.dart';
import 'package:simple_chinese/data/sentences/sentence_bank.dart';
import 'package:simple_chinese/data/srs/srs_scheduler.dart';

/// Kiểm tra kho câu trên nội dung thật trong assets.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late SentenceRepository repo;
  var now = DateTime(2026, 12, 28, 9);

  setUp(() async {
    now = DateTime(2026, 12, 28, 9);
    db = AppDatabase(NativeDatabase.memory());
    await ContentImporter(db, AssetContentSource()).run();
    repo = SentenceRepository(
      db,
      stats: StatsRepository(db, clock: () => now),
      clock: () => now,
      random: Random(1),
    );
  });
  tearDown(() => db.close());

  Future<void> passLesson(String id) async {
    await db.into(db.lessonProgress).insert(
        LessonProgressCompanion.insert(lessonId: id, bestScore: const Value(100)));
    for (final w in await (db.select(db.words)..where((t) => t.lessonId.equals(id))).get()) {
      await db.into(db.cards).insert(
          CardsCompanion.insert(wordId: w.id, skill: CardSkill.read, due: now));
    }
  }

  test('chưa học gì thì không có câu; qua bài 1 thì chỉ mở câu gồm từ đã học', () async {
    expect(await repo.unlocked(), isEmpty);
    await passLesson('hsk1-l01');
    final known = {for (final w in await repo.knownWords()) w.hanzi};
    final sentences = await repo.unlocked();
    expect(sentences, isNotEmpty);
    for (final s in sentences) {
      expect(s.tokens.where((t) => t.inDictionary).map((t) => t.hanzi),
          everyElement(isIn(known)));
    }
  });

  test('học HSK 2 thì mở luôn câu HSK 1', () async {
    await passLesson('hsk2-l01');
    final sentences = await repo.unlocked();
    expect(sentences.length, greaterThan(150));
    expect(sentences.map((s) => s.lessonId), everyElement(anyOf(startsWith('hsk1'), 'hsk2-l01')));
    // Câu của bài vừa học được ưu tiên đưa ra trước.
    final session = await repo.session(SentenceSkill.translate, size: 5);
    expect(session.items.first.sentence.lessonId, 'hsk2-l01');
  });

  test('toàn bộ nội dung: ghép các ô từ luôn ra đúng câu, không trùng khoá', () async {
    await passLesson('hsk3-l20');
    for (final w in await db.select(db.words).get()) {
      await db.into(db.cards).insertOnConflictUpdate(
          CardsCompanion.insert(wordId: w.id, skill: CardSkill.listen, due: now));
    }
    final sentences = await repo.unlocked();
    expect(sentences.length, greaterThan(1000));
    expect({for (final s in sentences) s.key}, hasLength(sentences.length));
    for (final s in sentences) {
      expect(s.tokens.map((t) => t.hanzi).join(), s.key);
      expect(normalizeHanzi(s.hanzi), s.key);
    }
  });

  test('ghi kết quả: có lịch ôn riêng từng kỹ năng, không ăn vào hạn mức thẻ mới', () async {
    await passLesson('hsk1-l01');
    final first = (await repo.session(SentenceSkill.translate, size: 1)).items.single;
    await repo.record(first, Rating.good);

    final today = await StatsRepository(db, clock: () => now).today();
    expect((today.reviews, today.newCards, today.xp), (1, 0, 10));
    expect((await repo.counts(SentenceSkill.listen)).fresh, (await repo.unlocked()).length);

    now = now.add(const Duration(days: 1));
    expect((await repo.counts(SentenceSkill.translate)).due, 1);
    final next = (await repo.session(SentenceSkill.translate, size: 3)).items;
    expect(next.first.sentence.key, first.sentence.key); // câu đến hạn đi trước
    expect(next.first.card.reps, 1);
  });
}
