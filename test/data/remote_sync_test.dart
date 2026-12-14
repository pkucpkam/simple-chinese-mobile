import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:simple_chinese/data/db/app_database.dart';
import 'package:simple_chinese/data/models/custom_deck.dart';
import 'package:simple_chinese/data/remote/firestore_rest.dart';
import 'package:simple_chinese/data/remote/remote_sync.dart';
import 'package:simple_chinese/data/repositories/backup_repository.dart';
import 'package:simple_chinese/data/repositories/deck_repository.dart';

// ----------------------------------------------------------- Firestore giả

/// Mã hoá JSON thường sang dạng giá trị Firestore REST.
Map<String, dynamic> enc(Object? v) => switch (v) {
      null => {'nullValue': null},
      bool b => {'booleanValue': b},
      int i => {'integerValue': '$i'},
      double d => {'doubleValue': d},
      String s => {'stringValue': s},
      List l => {
          'arrayValue': {'values': l.map(enc).toList()},
        },
      Map m => {
          'mapValue': {
            'fields': {for (final e in m.entries) e.key as String: enc(e.value)},
          },
        },
      _ => throw ArgumentError(v),
    };

/// Firestore trong bộ nhớ, trả lời như REST API (đường dẫn → dữ liệu).
class FakeFirestore {
  final Map<String, Map<String, dynamic>> docs = {};
  final List<String> requests = [];

  MockClient get client => MockClient((req) async {
        final path = req.url.path.split('/documents/').last;
        requests.add(path);
        Map<String, dynamic> docJson(String p) => {
              'name': 'projects/p/databases/(default)/documents/$p',
              'fields': (enc(docs[p])['mapValue'] as Map)['fields'],
            };
        if (docs.containsKey(path)) {
          return http.Response.bytes(utf8.encode(jsonEncode(docJson(path))), 200);
        }
        // Collection: các doc nằm ngay dưới đường dẫn.
        final children = docs.keys
            .where((k) => k.startsWith('$path/') && !k.substring(path.length + 1).contains('/'))
            .toList();
        if (children.isEmpty && !docs.keys.any((k) => k.startsWith('$path/'))) {
          return http.Response('{"error":{"message":"not found"}}', 404);
        }
        return http.Response.bytes(
          utf8.encode(jsonEncode({'documents': children.map(docJson).toList()})),
          200,
        );
      });
}

void main() {
  group('decodeValue', () {
    test('giải mã đủ các kiểu lồng nhau', () {
      final raw = enc({
        'a': 1,
        'b': 'x',
        'c': [true, null, 2.5],
        'd': {'e': 'f'},
      });
      expect(decodeValue(raw), {
        'a': 1,
        'b': 'x',
        'c': [true, null, 2.5],
        'd': {'e': 'f'},
      });
      // Mảng rỗng: Firestore bỏ hẳn key "values".
      expect(decodeValue({'arrayValue': {}}), <Object?>[]);
    });
  });

  group('RemoteDeck.fromDoc', () {
    test('làm sạch dữ liệu nhập tay', () {
      final deck = RemoteDeck.fromDoc(const FirestoreDoc('d1', {
        'title': ' Công việc ',
        'order': 2,
        'version': 5,
        'words': [
          {'id': 'a', 'hanzi': '你好', 'pinyin': 'ni3hao3', 'meaningVi': 'xin chào'},
          {'hanzi': '谢谢', 'pinyin': 'xiè xie', 'meaningVi': 'cảm ơn'}, // thiếu id
          {'id': 'a', 'hanzi': '再见', 'pinyin': 'zàijiàn', 'meaningVi': 'tạm biệt'}, // trùng id
          {'id': 'c', 'hanzi': '', 'meaningVi': 'thiếu chữ'},
          {'id': 'd', 'hanzi': '书', 'meaningVi': ''},
          'rác',
        ],
      }));
      expect(deck.title, 'Công việc');
      expect(deck.order, 2);
      expect(deck.version, 5);
      expect(deck.words.map((w) => w.id), ['a', '谢谢']);
      expect(deck.words.first.pinyin, 'nǐ hǎo');
      expect(deck.words.map((w) => w.order), [0, 1]);
    });

    test('normalizePinyin', () {
      expect(normalizePinyin(' Ni3  Hao3 '), 'nǐ hǎo');
      expect(normalizePinyin('lv4'), 'lǜ');
      expect(normalizePinyin('xiè  xie'), 'xiè xie');
      expect(normalizePinyin(''), '');
    });
  });

  group('DeckRepository', () {
    late AppDatabase db;
    late DeckRepository repo;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DeckRepository(db);
    });
    tearDown(() => db.close());

    RemoteDeck deck(String id, List<String> hanzi) => RemoteDeck(
          id: id,
          title: id,
          words: [
            for (final (i, h) in hanzi.indexed)
              CustomWord(deckId: id, id: h, hanzi: h, pinyin: 'x', meaningVi: 'n$h', order: i),
          ],
        );

    test('ghi kết quả + tính mức nhớ + đếm trong danh sách bộ từ', () async {
      await repo.replaceAll([deck('d1', ['一', '二', '三'])]);
      for (var i = 0; i < 3; i++) {
        await repo.recordAnswer(deckId: 'd1', wordId: '一', correct: true);
      }
      await repo.recordAnswer(deckId: 'd1', wordId: '二', correct: true);
      await repo.recordAnswer(deckId: 'd1', wordId: '二', correct: false);

      final entries = {for (final e in await repo.entries('d1')) e.word.id: e.stat};
      expect(entries['一']!.mastery, Mastery.known);
      expect(entries['二']!.mastery, Mastery.weak);
      expect(entries['二']!.correct, 1);
      expect(entries['三']!.mastery, Mastery.fresh);

      final d = (await repo.watchDecks().first).single;
      expect((d.total, d.known, d.weak), (3, 1, 1));
    });

    test('đồng bộ lại thay nội dung nhưng giữ kết quả luyện tập', () async {
      await repo.replaceAll([deck('d1', ['一', '二'])]);
      await repo.recordAnswer(deckId: 'd1', wordId: '一', correct: true);

      await repo.replaceAll([deck('d1', ['一', '四']), deck('d2', ['五'])]);
      final entries = await repo.entries('d1');
      expect(entries.map((e) => e.word.id), ['一', '四']);
      expect(entries.first.stat.correct, 1);
      expect((await repo.watchDecks().first).map((d) => d.id), ['d1', 'd2']);

      // Bộ bị xoá trên Firestore → mất khỏi app.
      await repo.replaceAll([]);
      expect(await repo.watchDecks().first, isEmpty);
    });

    test('backup gồm cả kết quả luyện bộ từ', () async {
      await repo.recordAnswer(deckId: 'd1', wordId: '一', correct: false);
      final backup = BackupRepository(db);
      final raw = await backup.exportString();
      await repo.resetStats('d1');
      await backup.import(raw);
      final rows = await db.select(db.customWordStats).get();
      expect(rows.single.wrong, 1);
    });
  });

  group('RemoteSync', () {
    late AppDatabase db;
    late FakeFirestore fake;
    late FirestoreRest fs;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      fake = FakeFirestore();
      fs = FirestoreRest(projectId: 'p', client: fake.client);
    });
    tearDown(() => db.close());

    Map<String, dynamic> wordsFile(int v, String meaning) => {
          'contentVersion': v,
          'level': 1,
          'items': [
            {
              'id': 'w1',
              'hanzi': '你',
              'pinyin': 'nǐ',
              'hanViet': 'nhĩ',
              'meaningVi': meaning,
              'lessonId': 'l1',
            },
          ],
        };

    test('tải nội dung + bộ từ; lần sau chỉ tải file có phiên bản mới', () async {
      fake.docs['packs/hsk1'] = {
        'versions': {'words': 3},
      };
      fake.docs['packs/hsk1/files/words'] = wordsFile(3, 'bạn');
      fake.docs['decks/d1'] = {
        'title': 'Bộ 1',
        'words': [
          {'id': 'a', 'hanzi': '书', 'pinyin': 'shu1', 'meaningVi': 'sách'},
        ],
      };

      final sync = RemoteSync(db, fs, DeckRepository(db));
      final first = await sync.run();
      expect(first.content.imported, ['hsk1/words']);
      expect(first.decks, 1);
      expect((await db.select(db.words).getSingle()).meaningVi, 'bạn');
      expect((await DeckRepository(db).entries('d1')).single.word.pinyin, 'shū');

      // Không đổi gì → không tải lại file words (chỉ đọc packs + decks).
      fake.requests.clear();
      final second = await sync.run();
      expect(second.content.upToDate, contains('hsk1/words'));
      expect(fake.requests, isNot(contains('packs/hsk1/files/words')));

      // Admin sửa → phiên bản tăng → tải lại.
      fake.docs['packs/hsk1'] = {
        'versions': {'words': 4},
      };
      fake.docs['packs/hsk1/files/words'] = wordsFile(4, 'anh, chị');
      await sync.run();
      expect((await db.select(db.words).getSingle()).meaningVi, 'anh, chị');
    });

    test('Firestore trống: không lỗi, xoá bộ từ cũ', () async {
      await DeckRepository(db).replaceAll([const RemoteDeck(id: 'old', title: 'cũ')]);
      final r = await RemoteSync(db, fs, DeckRepository(db)).run();
      expect(r.decks, 0);
      expect(await db.select(db.customDecks).get(), isEmpty);
    });

    test('lỗi quyền truy cập → FirestoreException, dữ liệu cũ còn nguyên', () async {
      await DeckRepository(db).replaceAll([const RemoteDeck(id: 'old', title: 'cũ')]);
      final denied = FirestoreRest(
        projectId: 'p',
        client: MockClient((_) async =>
            http.Response('{"error":{"message":"Missing or insufficient permissions."}}', 403)),
      );
      await expectLater(
        RemoteSync(db, denied, DeckRepository(db)).run(),
        throwsA(isA<FirestoreException>()),
      );
      expect(await db.select(db.customDecks).get(), hasLength(1));
    });
  });
}
