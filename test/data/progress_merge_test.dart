import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simple_chinese/data/db/app_database.dart';
import 'package:simple_chinese/data/repositories/backup_repository.dart';

void main() {
  // Mỗi test mở nhiều DB riêng biệt để giả lập nhiều máy.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase phone, web;

  setUp(() {
    phone = AppDatabase(NativeDatabase.memory());
    web = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    await phone.close();
    await web.close();
  });

  Future<int> addCard(AppDatabase db, String wordId, {DateTime? reviewed, int reps = 0}) =>
      db.into(db.cards).insert(CardsCompanion.insert(
            wordId: wordId,
            skill: CardSkill.read,
            due: DateTime(2027),
            createdAt: Value(DateTime(2026)),
            lastReview: Value(reviewed),
            reps: Value(reps),
          ));

  Future<void> addLog(AppDatabase db, int cardId, DateTime at) => db
      .into(db.reviewLogs)
      .insert(ReviewLogsCompanion.insert(cardId: cardId, rating: 3, reviewedAt: at));

  Future<void> mergeInto(AppDatabase target, AppDatabase source) async =>
      BackupRepository(target).merge(await BackupRepository(source).exportString());

  test('thẻ: giữ bản ôn gần nhất, giữ id máy này dù id hai bên trùng nhau', () async {
    // Cùng id 1 nhưng là hai từ khác nhau ở mỗi máy.
    final phoneA = await addCard(phone, 'a', reviewed: DateTime(2026, 12, 1), reps: 1);
    final webB = await addCard(web, 'b', reviewed: DateTime(2026, 12, 2), reps: 7);
    final webA = await addCard(web, 'a', reviewed: DateTime(2026, 12, 3), reps: 2);
    expect(phoneA, webB);
    await addLog(phone, phoneA, DateTime(2026, 12, 1));
    await addLog(web, webB, DateTime(2026, 12, 2));
    await addLog(web, webA, DateTime(2026, 12, 3));

    await mergeInto(phone, web);

    final cards = {for (final c in await phone.select(phone.cards).get()) c.wordId: c};
    expect(cards['a']!.id, phoneA);
    expect(cards['a']!.reps, 2);
    expect(cards['b']!.reps, 7);

    // Mỗi dòng lịch sử vẫn trỏ đúng thẻ của nó.
    final wordOf = {for (final c in cards.values) c.id: c.wordId};
    final logs = await phone.select(phone.reviewLogs).get();
    expect({for (final l in logs) (wordOf[l.cardId], l.reviewedAt.day)},
        {('a', 1), ('a', 3), ('b', 2)});
  });

  test('gộp lặp lại không nhân đôi dữ liệu', () async {
    await addLog(web, await addCard(web, 'a', reviewed: DateTime(2026, 12, 1)), DateTime(2026, 12, 1));
    await web.into(web.dailyStats).insert(
        DailyStatsCompanion.insert(date: '2026-12-01', xp: const Value(30)));

    await mergeInto(phone, web);
    await mergeInto(phone, web);
    await mergeInto(web, phone);

    for (final db in [phone, web]) {
      expect(await db.select(db.cards).get(), hasLength(1));
      expect(await db.select(db.reviewLogs).get(), hasLength(1));
      expect((await db.select(db.dailyStats).getSingle()).xp, 30);
    }
  });

  test('bài học lấy điểm cao nhất, cài đặt lấy theo mây', () async {
    Future<void> seed(AppDatabase db, int score, DateTime? done, String limit) async {
      await db.into(db.lessonProgress).insert(LessonProgressCompanion.insert(
          lessonId: 'l1', bestScore: Value(score), completedAt: Value(done)));
      await db.into(db.settings).insert(SettingsCompanion.insert(key: 'daily_new_limit', value: limit));
    }

    await seed(phone, 90, null, '10');
    await seed(web, 80, DateTime(2026, 12, 5), '20');
    await mergeInto(phone, web);

    final lesson = await phone.select(phone.lessonProgress).getSingle();
    expect(lesson.bestScore, 90);
    expect(lesson.completedAt, DateTime(2026, 12, 5));
    expect((await phone.select(phone.settings).getSingle()).value, '20');
  });
}
