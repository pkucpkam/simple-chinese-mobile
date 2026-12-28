import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simple_chinese/app/app.dart';
import 'package:simple_chinese/app/router.dart';
import 'package:simple_chinese/app/routes.dart';
import 'package:simple_chinese/app/strings.dart';
import 'package:simple_chinese/core/audio/audio_service.dart';
import 'package:simple_chinese/core/audio/recorder_service.dart';
import 'package:simple_chinese/data/db/app_database.dart';
import 'package:simple_chinese/data/models/daily_plan.dart';
import 'package:simple_chinese/data/providers.dart';
import 'package:simple_chinese/data/repositories/settings_repository.dart';
import 'package:simple_chinese/features/sentence/widgets/sentence_exercise_view.dart';

class _SilentAudio implements AudioService {
  @override
  Future<bool> play({required String text, String? assetPath, double speed = 1}) async => true;
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

/// Môi trường test không có plugin ghi âm.
class _NoRecorder extends Fake implements RecorderService {
  @override
  Future<void> dispose() async {}
}

/// Đi hết các màn luyện tập mới trên app thật với nội dung thật.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;

  Future<void> settle(WidgetTester tester, [int rounds = 8]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.7;
    addTearDown(tester.view.reset);
    // Asset được cache dưới dạng Future của test trước, đọc lại sẽ treo.
    rootBundle.clear();
    db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        audioServiceProvider.overrideWithValue(_SilentAudio()),
        recorderServiceProvider.overrideWithValue(_NoRecorder()),
      ],
      child: const SimpleChineseApp(),
    ));
    await settle(tester, 20);
    await tester.runAsync(() async {
      for (final id in ['hsk1-l01', 'hsk1-l02', 'hsk1-l03']) {
        await db.into(db.lessonProgress).insert(
            LessonProgressCompanion.insert(lessonId: id, bestScore: const Value(100)));
      }
      for (final w in await db.select(db.words).get()) {
        if (w.lessonId.compareTo('hsk1-l03') > 0) continue;
        await db.into(db.cards).insert(
            CardsCompanion.insert(wordId: w.id, skill: CardSkill.read, due: DateTime(2020)));
      }
      await SettingsRepository(db).setOnboardingDone();
    });
    final container = ProviderScope.containerOf(tester.element(find.byType(SimpleChineseApp)));
    await tester.tap(find.text(S.next));
    await settle(tester);
    await tester.tap(find.text(S.next));
    await settle(tester);
    await tester.tap(find.text(S.skip));
    await settle(tester);
    container.read(routerProvider).go(Routes.review);
    await settle(tester);
  }

  Future<void> open(WidgetTester tester, String route) async {
    final container = ProviderScope.containerOf(tester.element(find.byType(SimpleChineseApp)));
    container.read(routerProvider).push(route);
    await settle(tester);
  }

  Future<void> closeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await tester.pump(const Duration(seconds: 2));
    await closing;
  }

  /// Làm đúng/sai câu đang hiện rồi bấm nút cuối.
  Future<void> answerTiles(WidgetTester tester, {required bool correctly}) async {
    final view = tester.widget<SentenceExerciseView>(find.byType(SentenceExerciseView));
    final tokens = view.task.sentence.tokens.map((t) => t.hanzi).toList();
    for (final t in correctly ? tokens : tokens.take(1)) {
      await tester.ensureVisible(find.text(t).last);
      await tester.pump();
      await tester.tap(find.text(t).last);
      await tester.pump();
    }
    await tester.ensureVisible(find.text(S.check));
    await tester.pump();
    await tester.tap(find.text(S.check));
    await settle(tester, 5);
  }

  testWidgets('dịch câu: sai → làm lại cuối lượt; "câu mình cũng đúng"; tổng kết', (tester) async {
    await openApp(tester);
    await open(tester, Routes.sentences('translate', level: 'easy', size: 2));

    await answerTiles(tester, correctly: false);
    expect(find.text(S.wrong), findsOneWidget);
    await tester.tap(find.text(S.continueLabel));
    await settle(tester);
    expect(find.text('2/3'), findsOneWidget); // câu sai được thêm vào cuối

    await answerTiles(tester, correctly: false);
    await tester.tap(find.text(S.mineIsCorrectToo));
    await settle(tester);
    expect(find.text('3/3'), findsOneWidget); // đã nhận đúng nên không thêm

    await answerTiles(tester, correctly: true);
    expect(find.text(S.correct), findsOneWidget);
    await tester.tap(find.text(S.continueLabel));
    await settle(tester);
    expect(find.text(S.practiceDone), findsOneWidget);
    expect(find.text('67%'), findsOneWidget);
    expect(await tester.runAsync(() => db.select(db.sentenceCards).get()), hasLength(2));
    final plan = await tester.runAsync(() => SettingsRepository(db).dailyPlan());
    expect(plan!.done, {DailyStep.translate});
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });

  testWidgets('gõ câu và nghe câu chạy tới phần chữa', (tester) async {
    await openApp(tester);
    await open(tester, Routes.sentences('translate', level: 'hard', size: 1));
    var view = tester.widget<SentenceExerciseView>(find.byType(SentenceExerciseView));
    await tester.enterText(find.byType(TextField), view.task.sentence.pinyin);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester, 5);
    expect(find.text(S.correct), findsOneWidget);
    await tester.tap(find.text(S.continueLabel));
    await settle(tester);

    await open(tester, Routes.sentences('listen', level: 'easy', size: 1));
    view = tester.widget<SentenceExerciseView>(find.byType(SentenceExerciseView));
    await tester.tap(find.text(view.task.sentence.vi));
    await settle(tester, 5);
    expect(find.text(S.correct), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });

  testWidgets('phản xạ: chơi hết ván, lưu kết quả', (tester) async {
    await openApp(tester);
    await open(tester, Routes.reflex);
    await tester.tap(find.text(S.reflexRead));
    await settle(tester, 2);
    // Bấm luôn đáp án đầu tiên: đúng hay sai đều phải ghi lại một lượt.
    final words = (await tester.runAsync(() => db.select(db.words).get()))!;
    final meanings = {for (final w in words) w.meaningVi};
    await tester.tap(find.byWidgetPredicate((w) => w is Text && meanings.contains(w.data)).first);
    for (var i = 0; i < 62; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await settle(tester);
    expect(find.text(S.reflexScore), findsOneWidget);
    expect(await tester.runAsync(() => db.select(db.wordReflexes).get()), isNotEmpty);
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });

  testWidgets('tab Ôn tập, bảng chọn độ khó, Học 10 phút, đóng vai', (tester) async {
    await openApp(tester);
    expect(find.text(S.dailyTitle), findsOneWidget);
    await tester.ensureVisible(find.text(S.translateSentences));
    await tester.pump();
    await tester.tap(find.text(S.translateSentences));
    await settle(tester);
    expect(find.textContaining('câu đã mở'), findsOneWidget);
    await tester.tap(find.text(S.startPractice));
    await settle(tester);
    expect(find.byType(SentenceExerciseView), findsOneWidget);

    await open(tester, Routes.daily);
    await tester.tap(find.text(S.dailyStart));
    await settle(tester);
    expect(find.text('1/10'), findsOneWidget); // hạn mức 10 thẻ mới mỗi ngày

    await open(tester, Routes.shadowing);
    await tester.tap(find.textContaining('Bài 1 ·'));
    await settle(tester);
    await tester.ensureVisible(find.text('Vai B'));
    await tester.pump();
    await tester.tap(find.text('Vai B'));
    await settle(tester);
    expect(find.text(S.theirTurn), findsOneWidget);
    await tester.tap(find.text(S.continueLabel));
    await settle(tester);
    expect(find.text(S.yourTurn), findsOneWidget);
    expect(find.text(S.tapToRecord), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });
}
