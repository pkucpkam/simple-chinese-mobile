import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:simple_chinese/data/db/app_database.dart';
import 'package:simple_chinese/data/models/daily_plan.dart';
import 'package:simple_chinese/data/repositories/backup_repository.dart';
import 'package:simple_chinese/data/repositories/reflex_repository.dart';
import 'package:simple_chinese/data/repositories/settings_repository.dart';
import 'package:simple_chinese/data/repositories/stats_repository.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('nâng cấp DB từ bản 2 (app 1.4.0): thêm bảng mới, giữ tiến độ cũ', () async {
    final dir = await Directory.systemTemp.createTemp('simple_chinese_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File(p.join(dir.path, 'app.sqlite'));

    // Dựng lại DB bản 2 bằng cách gỡ những gì bản 3 thêm vào.
    var db = AppDatabase(NativeDatabase(file));
    await db.into(db.cards).insert(
        CardsCompanion.insert(wordId: 'a', skill: CardSkill.read, due: DateTime(2027)));
    await db.customStatement('DROP TABLE sentence_cards');
    await db.customStatement('DROP TABLE word_reflexes');
    await db.customStatement('PRAGMA user_version = 2');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    expect(await db.select(db.sentenceCards).get(), isEmpty);
    expect(await db.select(db.wordReflexes).get(), isEmpty);
    expect((await db.select(db.cards).getSingle()).wordId, 'a');
    await db.close();
  });

  group('hai máy', () {
    late AppDatabase phone, web;
    setUp(() {
      phone = AppDatabase(NativeDatabase.memory());
      web = AppDatabase(NativeDatabase.memory());
    });
    tearDown(() async {
      await phone.close();
      await web.close();
    });

    Future<void> addSentence(AppDatabase db, String key, DateTime at, int reps) =>
        db.into(db.sentenceCards).insert(SentenceCardsCompanion.insert(
              sentenceKey: key,
              skill: SentenceSkill.translate,
              due: DateTime(2027),
              lastReview: Value(at),
              reps: Value(reps),
            ));

    test('gộp lịch ôn câu, thống kê phản xạ, kỷ lục và buổi học hôm nay', () async {
      await addSentence(phone, '你好吗', DateTime(2026, 12, 1), 1);
      await addSentence(web, '你好吗', DateTime(2026, 12, 2), 2);
      await addSentence(web, '我很好', DateTime(2026, 12, 2), 1);
      await web.into(web.wordReflexes).insert(
          WordReflexesCompanion.insert(wordId: 'w', correct: const Value(3)));
      await SettingsRepository(phone).setReflexBest('read', 200);
      await SettingsRepository(web).setReflexBest('read', 90);
      await SettingsRepository(phone).setDailyPlan(
          const DailyPlan(date: '2026-12-02', done: {DailyStep.reflex}));
      await SettingsRepository(web).setDailyPlan(
          const DailyPlan(date: '2026-12-02', done: {DailyStep.words}));

      await BackupRepository(phone).merge(await BackupRepository(web).exportString());

      final reps = {
        for (final c in await phone.select(phone.sentenceCards).get()) c.sentenceKey: c.reps,
      };
      expect(reps, {'你好吗': 2, '我很好': 1});
      expect((await phone.select(phone.wordReflexes).getSingle()).correct, 3);
      expect(await SettingsRepository(phone).reflexBest('read'), 200);
      expect((await SettingsRepository(phone).dailyPlan()).done,
          {DailyStep.words, DailyStep.reflex});
    });

    test('khôi phục file sao lưu của app cũ không xoá lịch ôn câu', () async {
      await addSentence(phone, '你好吗', DateTime(2026, 12, 1), 1);
      await BackupRepository(phone).import(
          '{"app":"simple_chinese","format":1,"tables":{"cards":[],"review_logs":[]}}');
      expect(await phone.select(phone.sentenceCards).get(), hasLength(1));
    });
  });

  test('lưu ván phản xạ: tính trung bình, kỷ lục, và ưu tiên từ yếu', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = ReflexRepository(db,
        settings: SettingsRepository(db), stats: StatsRepository(db));
    ReflexAnswer answer(String id, bool ok, int ms) =>
        ReflexAnswer(wordId: id, correct: ok, elapsed: Duration(milliseconds: ms));
    Future<bool> save(int score) => repo.saveRound(
          mode: 'read',
          score: score,
          minutes: 1,
          answers: [answer('nhanh', true, 800), answer('nhanh', true, 1200), answer('sai', false, 900)],
        );

    expect(await save(50), isTrue);
    expect(await save(40), isFalse);
    expect(await repo.best('read'), 50);
    final rows = {for (final r in await db.select(db.wordReflexes).get()) r.wordId: r};
    expect((rows['nhanh']!.correct, rows['sai']!.wrong), (4, 2));
    expect(rows['nhanh']!.averageMs, inInclusiveRange(800, 1200));
    final weights = await repo.weights();
    expect(weights['sai'], greaterThan(weights['nhanh']!));
  });

  test('buổi học: đọc lại đúng, sang ngày mới thì làm lại từ đầu', () {
    final plan = DailyPlan.today().complete(DailyStep.words);
    expect(DailyPlan.parse(plan.encode()).forToday().done, {DailyStep.words});
    expect(DailyPlan.parse('2020-01-01|words').forToday().done, isEmpty);
    expect(DailyPlan.parse('hỏng').done, isEmpty);
  });
}
